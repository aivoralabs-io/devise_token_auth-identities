# Changelog

## 0.2.0 - 2026-12-23

The first public version.

- A provider is linked to the user with the same email only when the provider confirms that email
  (`config.email_verified`).
- Many identities of one user, sessions kept per domain, a generator of the migration, the model and the initializer.
