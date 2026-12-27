# rails-admin-lite

[![CI](https://github.com/Trysac/u537-rails-admin-lite/actions/workflows/ci.yml/badge.svg)](https://github.com/Trysac/u537-rails-admin-lite/actions/workflows/ci.yml)

A mountable Rails engine that builds list, search, create, edit and delete screens from Active Record models with little setup. It reads the columns of each model and renders plain HTML in which every input has a `label` with a matching `for`. Access is denied by default: until an authorization block is declared, every request answers `403`.

## Installation

The package is not published; install it from the repository by adding this line to the `Gemfile`:

```text
gem "u537-rails-admin-lite", github: "Trysac/u537-rails-admin-lite"
```

## Usage

Register the models and declare the permission check, for example in `config/initializers/rails_admin_lite.rb`:

```ruby
require "trysac/rails_admin_lite"

Trysac::RailsAdminLite.register(Book)
Trysac::RailsAdminLite.register(Author, only: [:index, :show])
Trysac::RailsAdminLite.authorize { |controller| controller.request.remote_ip == "127.0.0.1" }
```

Then mount the engine in `config/routes.rb`:

```ruby
mount Trysac::RailsAdminLite::Engine => "/admin"
```

`GET /admin/books` lists the rows. The block given to `authorize` receives the controller and must return a truthy value to allow the request.

## Public API

- `Trysac::RailsAdminLite.register(model, only: [...])`: registers an Active Record model. `only` limits the served actions; any other action of that model answers `404`.
- `Trysac::RailsAdminLite.authorize { |controller| ... }`: declares the permission check. Without it, or when the block returns a falsy value, the request answers `403`.
- `Trysac::RailsAdminLite::Engine`: the Rails engine to mount.
- Errors derive from `ArgumentError` and carry a stable `code`.

## Behaviour

- Columns: `id` is shown but never written; `created_at`, `updated_at` and every column whose name matches `password`, `token`, `secret` or `digest` are never shown and ignored on write.
- Search: `?q=text` looks in the text columns; the wildcards `%`, `_` and `\` are escaped. The text is cut at 100 characters.
- Order: `?sort=column&dir=desc`; only the names of shown columns are accepted, anything else gives the default order (by primary key).
- Pages: 25 rows per page, `?page=2`.
- Fields: boolean, integer, decimal, date, datetime, text and enum columns give the matching input; a `belongs_to` gives a list of at most 100 options.
- Limits: at most 200 registered models.
- Deletion needs a `DELETE` request with a valid CSRF token.
- All values are escaped by ActionView tag helpers. The screens use their own HTML page, not the layout of the application.

## Tested with

Rails 8.1 and in-memory SQLite, inside a small application written in the specs. Other databases were not tested.

## How to verify

```text
bundle install
bundle exec rspec
ruby scripts/check.rb
```

The specs run the real framework: engine mounted, routes, controllers, rendered pages and an Active Record model, and they run the Ruby examples of this README.

## Security

See [docs/SECURITY.md](docs/SECURITY.md) for the threat model and its limits.

## Documentation

See `docs/ARCHITECTURE.md`.
