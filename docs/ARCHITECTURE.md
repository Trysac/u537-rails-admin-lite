# Architecture

`Trysac::RailsAdminLite` is a mountable Rails engine. Everything lives under `lib/` because the gem only packages that folder.

## Parts

| File | Role |
|---|---|
| `lib/trysac/rails_admin_lite.rb` | Public API: `register`, `authorize`, `resources`, `resource_for`, `authorization_for`, `reset!`. State is guarded by a mutex; at most 200 models. |
| `errors.rb` | `Error` (an `ArgumentError`) with a stable `code`, and its subclasses. |
| `resource.rb` | A registered model: which columns are shown, written, searched and sorted; the field kind of each column; paths. |
| `query.rb` | Search, order and page of a list from untrusted parameters (text cut at 100, page clamped, sort by whitelist, LIKE wildcards escaped). |
| `page.rb` | Builds the HTML with ActionView tag helpers, so every value is escaped. |
| `engine.rb` | The `Rails::Engine` and its eight routes. |
| `engine/app/controllers/.../resources_controller.rb` | One controller for all models, autoloaded by the engine. |

## Request flow

1. Permission check (`403`, deny by default).
2. CSRF check for non-GET requests (`422`).
3. Registered model and served action (`404` otherwise).
4. The action runs; writes only accept the editable columns.

## Decisions

- The HTML is built in Ruby instead of `.erb` templates, because template files are not an allowed file type in this repository.
- Columns that look sensitive are filtered by name; this is a safety net, not a replacement for the application's own authorization.
- The registry is process-wide state, like a Rails initializer; `reset!` exists for tests.
