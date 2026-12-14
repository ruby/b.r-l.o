---
name: redmine
description: Use the Redmine MCP server to investigate issues and wiki pages, follow changes through comments and linked commits, and make requested updates to tickets and relations.
---

# Work with Redmine

## Find the discussion

For an issue URL, pass the number after `/issues/` to `get_issue` as `id`. Read `journals` in order. A journal can record a field change without a comment. Check `related_issues` for duplicates and `changesets` for linked commits. An absent `changesets` field means no links are visible to this account.

Use `search` for words in descriptions, comments or wiki pages. All query words must match. Follow a hit with `get_issue` or `get_wiki_page` to read beyond the excerpt. Use `list_issues` for structured filters. It defaults to open issues, so include `"status":"any"` when looking for past resolutions. Both tools return `total_count`, `limit` and `offset` for pagination.

## Make a requested change

Check `whoami` for the account and text formatting. Use `list_projects` to resolve project identifiers and `project_metadata` for field values and permissions. The workflow may limit status transitions further.

Use `create_issue` for a new ticket. To comment, pass `id` and `notes` to `update_issue`. Set `private_notes` to true for a private comment. Keep private material out of public replies. To edit a comment, read its current text and pass `journals[].id` as `journal_id` to `update_journal` with the full replacement text. Omit `private_notes` to preserve visibility.

Use `link_issues` for a relation between tickets. Check its direction from `issue_id` to `target_issue_id`. Use the returned `relation_id` with `unlink_issues` to remove that relation.

Use `link_changeset` with `issue_id` and `revision` for a commit Redmine has already fetched. Supply the repository's project or repository identifier if the revision is ambiguous. Linking leaves the issue status unchanged. A `not found` result usually means Redmine has not fetched the commit yet. Once fetched, a commit whose message references the issue is linked automatically, so check `changesets` before linking.

After an uncertain write, check the current state before retrying to avoid duplicate tickets or comments.
