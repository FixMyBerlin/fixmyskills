# Docker: label what you create

Many sessions share this machine's Docker. When you create a container or volume outside Compose, make its owner visible:

- Give it a descriptive name and two labels: `--label owner.session="${CLAUDE_CODE_HOST_SESSION_ID:-${CLAUDE_CODE_SESSION_ID:-unknown}}" --label owner.purpose="<what for>"`.
- Create a volume with `docker volume create` and these labels before you mount it. `docker run -v <name>:…` creates it without labels.
- Images such as Postgres create an anonymous volume for their data. Mount a named, labelled volume on that path, or use `--rm` for throwaway data.
- Never put these labels in a Compose file: a changed value recreates containers and can cost a volume its data. Compose stacks are traced by their project and folder.
- A label says whom to ask. It is never permission to delete what another session created, also when that session is archived or gone. Your own resources you clean up with skill `wrap-up`.
