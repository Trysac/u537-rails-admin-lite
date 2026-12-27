# Build admin screens in Ruby with ActionView helpers and deny access by default

Status: accepted (generated, pending human review)

## Context

The engine must show Active Record models with little setup, escape every value, protect deletion with CSRF and avoid accidental exposure. The repository only accepts a fixed set of file types (no .erb) and the gem only packages lib/, so views and controllers must live in lib/ and cannot be template files.

## Decision

The screens are rendered by a Page class that composes ActionView tag helpers (which escape values) inside one engine controller autoloaded from lib/trysac/rails_admin_lite/engine/app/controllers. Authorization is deny by default: without a block given to RailsAdminLite.authorize every request answers 403. Columns, sort names and writable attributes come from whitelists derived from the model columns; search wildcards are escaped.

## Consequences

No template files to override; customizing the HTML means changing Page. The screens use their own document instead of the host layout. Sensitive-looking columns are hidden by name, which is a safety net only. The registry is process-wide state with a 200-model cap. Only in-memory SQLite with Rails 8.1 was tested.
