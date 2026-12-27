# Testing

## Running

```sh
bundle exec rspec        # specs, property specs included
ruby scripts/check.rb    # every gate, as CI runs it
```

## Policy

- Line coverage of `lib/` (measured by SimpleCov) must stay at or above 80 %; the gate fails below it, and `# :nocov:` or `# simplecov:disable` comments in `lib/` fail it too.
- Specs exercise the public API and assert observable effects: returned values, raised errors (`raise_error`) and their messages.
- Property specs state invariants such as idempotence or round trips over inputs generated with a seeded `Random`, so every run checks the same cases.
- Each bug fix starts with a failing spec that reproduces it.
- Specs are deterministic: no network, no wall clock, no dependence on order (RSpec runs them in random order).

## Tiers

- Local tier (every gate run, coverage measured here): unit and property specs, plus conformance on small fixtures kept in the repository.
- CI tier: conformance that needs an external tool or a download is tagged `:conformance`; the tests gate excludes that tag unless `scripts/check.rb` runs with `FABRICA_CI=1`. Specs call `skip` with a clear message when their tool is missing.

## Layout

Specs live in `spec/`, mirroring `lib/` (`spec/trysac/rails_admin_lite/*_spec.rb`), and start with `require "spec_helper"`. Request specs run the real framework: engine mounted, routes, controllers, rendered pages and an in-memory SQLite Active Record model. Fixtures and golden files go in `spec/fixtures/`, read with `File.join(__dir__, "fixtures", ...)` relative to the spec.
