# Project record

## Objective

A mountable Rails engine that builds list, search, create, edit and delete screens from Active Record models with little setup, with a permission check that must be declared. Every internal application needs a screen to look at and correct data; this engine reads the models' columns and gives plain, accessible screens.

## Scope

- In scope: the public API documented in [README.md](../README.md): `RailsAdminLite.register`, `RailsAdminLite.authorize` and `RailsAdminLite::Engine`; list, search, sort, paginate, create, edit and delete for Active Record models; Rails 8.1 on SQLite.
- Out of scope: roles, file uploads, charts, nested forms and a JavaScript build; anything that needs dependencies or I/O without an accepted ADR.

## Timeline

| Date | Event                                                 |
| ---- | ----------------------------------------------------- |
| 2026 | Repository created from the factory utility template. |

## Effort metrics

Measured values only; a value that has not been measured stays "pending measurement".

| Metric                  | Value               |
| ----------------------- | ------------------- |
| Tokens (input / output) | 859705 / 128773     |
| Hours (human)           | pending measurement |
| Cost (USD)              | 0.9464              |
