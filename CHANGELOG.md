# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Mountable `Trysac::RailsAdminLite::Engine` that builds list, search, sort, pagination, create, edit and delete screens from Active Record models, with `RailsAdminLite.register`, a deny-by-default `RailsAdminLite.authorize`, escaped search wildcards, whitelisted sorting and CSRF-protected deletion.
- Initial project structure from the factory utility template.
