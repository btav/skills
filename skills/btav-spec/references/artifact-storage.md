# Planning artifacts

Use a destination the user supplies before applying defaults. If the user requests an in-chat draft, keep it in the reply.

When `OBSIDIAN_VAULT_PATH` is exported and non-empty, use `$OBSIDIAN_VAULT_PATH/btav/<project>/<change>/` for the default destination. The value is an absolute path to an existing local vault folder. Treat the path as data and quote it in shell commands. Create only the note directories beneath it.

Use the target repository's name for `<project>` and a short, descriptive slug for `<change>`. For work without a checkout, use the named project. Inspect any existing destination before writing. Reuse it for the same project and change, and choose a distinct path if the name collides with unrelated notes.

Save a quick plan as `plan.md` and paired specs as `product.md` and `tech.md`. In an external note, identify the target project and, if available, record its checkout root and repository identity so the note can be used from the right checkout. Keep links between the paired specs relative.

When the variable is unset or empty, return a quick plan in chat and use the project's spec convention for paired specs, defaulting to `docs/specs/<change>/` in the target repository. If a requested or configured destination is invalid, unavailable, or blocked by the current mode or permissions, explain the specific reason and return the content in chat as unsaved. Honor the harness's normal permission flow and report the actual saved paths only after verifying the writes.
