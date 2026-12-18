# Module policy

A module has three places, all owned by its specialist:

| Path | Contents |
| --- | --- |
| `src/<module>/` | `domain/`, `ports/` and `adapters/` |
| `tests/<module>/` | Its tests |
| `docs/modules/<module>/` | How it works |

- The specialist changes the domain and the adapters freely. Port changes follow the [architecture policy](architecture.md#port-changes).
- The domain is tested with test doubles for its ports.
- Code, tests and documentation change in the same pull request.
- A large adapter can become its own module with its own specialist.
