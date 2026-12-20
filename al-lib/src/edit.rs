//! Change stored trees in place, for the program tests in al-bootstrap.
//!
//! The `al` edit commands run in the Al CLI, with the edit program and the
//! checker (`al-bootstrap/programs/edit.al.fnl` and `check.al.fnl`). What
//! is left here is what the program tests use to build their trees, until
//! they move to Fennel: plain writes that check nothing, so give them
//! positions and children that fit. Positions are 1-based, like
//! `:children` indexes in the export.

use crate::db::{self, Database};

impl Database {
    /// Every place `id` is a child, as (parent, 1-based position), ordered
    /// by parent then position.
    pub async fn parents(&self, id: i64) -> db::Result<Vec<(i64, usize)>> {
        self.node(id).await?;
        let rows: Vec<(i64, i64)> = sqlx::query_as(
            "SELECT parent_id, position FROM children WHERE child_id = ? ORDER BY parent_id, position",
        )
        .bind(id)
        .fetch_all(&self.pool)
        .await?;
        Ok(rows
            .into_iter()
            .map(|(parent, position)| (parent, position as usize + 1))
            .collect())
    }

    /// Makes `child` the child of `parent` at `position`, in place of the
    /// child there now.
    pub async fn set_child(&self, parent: i64, position: usize, child: i64) -> db::Result<()> {
        let mut children = self.node(parent).await?.children();
        children[position - 1] = child;
        self.rewrite_children(parent, &children).await
    }

    /// Puts `new` everywhere `old` is a child, and returns how many places
    /// changed.
    pub async fn replace(&self, old: i64, new: i64) -> db::Result<u64> {
        let result = sqlx::query("UPDATE children SET child_id = ? WHERE child_id = ?")
            .bind(new)
            .bind(old)
            .execute(&self.pool)
            .await?;
        Ok(result.rows_affected())
    }

    /// Inserts `child` at `position` among `parent`'s children, moving the
    /// child there and those after it one position later. The children
    /// must have no names, as in a list, a call, an `if`, or a body.
    pub async fn insert_child(&self, parent: i64, position: usize, child: i64) -> db::Result<()> {
        let mut children = self.node(parent).await?.children();
        children.insert(position - 1, child);
        self.rewrite_children(parent, &children).await
    }

    /// Replaces `id`'s children in one transaction. It deletes and
    /// reinserts them rather than shifting positions, which would collide
    /// with UNIQUE(parent_id, position) partway through an UPDATE.
    async fn rewrite_children(&self, id: i64, children: &[i64]) -> db::Result<()> {
        let mut tx = self.pool.begin().await?;
        sqlx::query("DELETE FROM children WHERE parent_id = ?")
            .bind(id)
            .execute(&mut *tx)
            .await?;
        for (position, child) in children.iter().enumerate() {
            sqlx::query("INSERT INTO children (parent_id, child_id, position) VALUES (?, ?, ?)")
                .bind(id)
                .bind(child)
                .bind(position as i64)
                .execute(&mut *tx)
                .await?;
        }
        tx.commit().await?;
        Ok(())
    }
}
