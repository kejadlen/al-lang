//! The outline program (programs/outline.al.fnl, compiled to outline.fnl):
//! `al tree` and `al path`.

use al_bootstrap::outline::{outline, path};
use al_lib::db::Database;

type TestResult = Result<(), Box<dyn std::error::Error>>;

#[tokio::test]
async fn outlines_every_kind_with_ids_and_positions() -> TestResult {
    let db = Database::open_in_memory().await?;
    let root = db
        .import(
            r#"{:kind :let :names ["f" "s"]
                :children [{:kind :fn :params ["x" "y"]
                            :children [{:kind :if
                                        :children [{:kind "<"
                                                    :children [{:kind :sym :name "x"}
                                                               {:kind :int :value -3}]}
                                                   {:kind :bool :value true}
                                                   {:kind "."
                                                    :children [{:kind :sym :name "y"}
                                                               {:kind :str :value "kind"}]}]}]}
                           {:kind ".."
                            :children [{:kind :str :value "a\"\n"}
                                       {:kind :call
                                        :children [{:kind :sym :name "tostring"}
                                                   {:kind :int :value 1}]}]}
                           {:kind :call
                            :children [{:kind :sym :name "f"}
                                       {:kind :list :children []}
                                       {:kind "."
                                        :children [{:kind :length
                                                    :children [{:kind :list :children []}]}
                                                   {:kind :list :children []}]}]}]}"#,
        )
        .await
        .unwrap();
    let expected = r#"22 let [f s]
 9   1 f: fn [x y]
 8     1: if
 3       1: <
 1         1: sym x
 2         2: int -3
 4       2: bool true
 7       3: .
 5         1: sym y
 6         2: str "kind"
14   2 s: ..
10     1: str "a\"\n"
13     2: call
11       1: sym tostring
12       2: int 1
21   3 body: call
15     1: sym f
16     2: list
20     3: .
18       1: length
17         1: list
19       2: list"#;
    assert_eq!(outline(&db, root, None).await?, expected);

    assert_eq!(
        outline(&db, root, Some(1)).await?,
        "22 let [f s]\n 9   1 f: fn [x y] ...\n14   2 s: .. ...\n21   3 body: call ..."
    );
    assert_eq!(outline(&db, root, Some(0)).await?, "22 let [f s] ...");
    // A leaf at the depth limit has nothing left out.
    assert_eq!(outline(&db, 1, Some(0)).await?, "1 sym x");
    Ok(())
}

#[tokio::test]
async fn path_labels_let_bindings_and_stops_at_the_cap() -> TestResult {
    let db = Database::open_in_memory().await?;
    let root = db
        .import(
            r#"{:kind :let :names ["f"]
                :children [{:kind :fn :params ["x"]
                            :children [{:kind :sym :name "x"}]}
                           {:kind :call
                            :children [{:kind :sym :name "f"}
                                       {:kind :int :value 7}]}]}"#,
        )
        .await
        .unwrap();
    // Ids: x 1, fn 2, f 3, 7 4, call 5, let 6.
    assert_eq!(root, 6);
    assert_eq!(
        path(&db, 4).await?,
        "6 let [f]\n5   2 body: call\n4     2: int 7"
    );
    assert_eq!(path(&db, 2).await?, "6 let [f]\n2   1 f: fn [x]");
    assert_eq!(path(&db, 6).await?, "6 let [f]");

    // A leaf under more parents than the cap prints the cap, then a note.
    let leaf = db.insert_literal(1).await?;
    for _ in 0..al_lib::load::MAX_PATHS + 1 {
        db.insert_list(&[leaf]).await?;
    }
    let text = path(&db, leaf).await?;
    assert_eq!(text.matches("path ").count(), al_lib::load::MAX_PATHS);
    assert!(text.ends_with("the rest are left out"), "{text}");
    Ok(())
}

#[tokio::test]
async fn outlines_fennel_forms_with_their_roles() -> TestResult {
    let db = Database::open_in_memory().await?;
    let root = db
        .import(
            r#"{:kind :fn :name "f" :params ["xs"] :children [
{:kind :var :name "n" :children [{:kind :int :value 0}]}
{:kind :each :names ["_" "v"] :children [
 {:kind :call :children [{:kind :sym :name "ipairs"} {:kind :sym :name "xs"}]}
 {:kind :set :children [{:kind :sym :name "n"} {:kind "+" :children [{:kind :sym :name "n"} {:kind :sym :name "v"}]}]}]}
{:kind :for :name "i" :children [{:kind :int :value 1} {:kind :int :value 2} {:kind :int :value 1} {:kind :nil}]}
{:kind :table :keys ["kind" "a b"] :children [{:kind :str :value "x"} {:kind "." :children [{:kind :sym :name "xs"} {:kind :int :value 1}]}]}
{:kind :let :names ["y"] :children [{:kind :nil} {:kind :local :name "z" :children [{:kind :nil}]} {:kind :do :children [{:kind :sym :name "y"}]}]}]}"#,
        )
        .await
        .unwrap();
    let expected = r#"28 fn f [xs]
 2   1: var n
 1     1: int 0
11   2: each [_ v]
 5     1 iterator: call
 3       1: sym ipairs
 4       2: sym xs
10     2 body: set
 6       1 target: sym n
 9       2 value: +
 7         1: sym n
 8         2: sym v
16   3: for i
12     1 start: int 1
13     2 stop: int 2
14     3 step: int 1
15     4 body: nil
21   4: table
17     1 "kind": str "x"
20     2 "a b": .
18       1: sym xs
19       2: int 1
27   5: let [y]
22     1 y: nil
24     2 body: local z
23       1: nil
26     3 body: do
25       1: sym y"#;
    assert_eq!(outline(&db, root, None).await?, expected);
    assert_eq!(
        path(&db, 25).await?,
        "28 fn f [xs]\n27   5: let [y]\n26     3 body: do\n25       1: sym y"
    );
    Ok(())
}
