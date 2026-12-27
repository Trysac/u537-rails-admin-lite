# Security notes

## Threat model

The gem `u537-rails-admin-lite` is a Rails engine. It serves administrative screens that read and write Active Record data. Its own defences:

**Defended**

- **Unauthorized access**: deny by default. Without `RailsAdminLite.authorize`, or when the block returns a falsy value, every request answers `403`.
- **Cross-site request forgery**: non-GET requests need a valid CSRF token (`422` otherwise); deletion needs a `DELETE` request, so a `GET` never deletes.
- **Unserved actions**: a model registered with `only:` answers `404` on other actions.
- **Mass assignment and sensitive columns**: `id`, `created_at`, `updated_at` and columns named like `password`, `token`, `secret` or `digest` are never shown and ignored on write.
- **SQL wildcard injection and sort injection**: search wildcards `%`, `_` and `\` are escaped; sort accepts only the names of shown columns.
- **Cross-site scripting**: every value is escaped by ActionView tag helpers.
- **Resource abuse from parameters**: search text is cut at 100 characters, pages hold 25 rows, `belongs_to` lists show at most 100 options.
- **Supply chain**: the runtime uses the standard library and Rails; `Gemfile.lock` is committed and installs are frozen; bundler-audit and OSV-Scanner run over the lock file; gitleaks scans for committed secrets.

**Not defended**

- Authentication and the rule itself: the permission block is written by the application; this library does not decide who may act, and the name-based filter is a safety net, not a replacement for the application's own authorization.
- Sensitive columns with other names are shown and written unless the application excludes them.
- Databases other than SQLite were not tested.
- Rate limiting, audit logging and brute-force protection are not provided.
- The screens are not hardened for the public internet; they are meant for internal use behind the application's network controls.

## Publishing

Releases are git tags. The package is not published on RubyGems; publishing requires an account with MFA, whose credentials are never stored in the repository.

To report a vulnerability, see [SECURITY.md](../SECURITY.md).
