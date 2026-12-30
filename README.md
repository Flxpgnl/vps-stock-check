# VPS-3 stock check

Every 5 minutes, or a little later when GitHub is busy, this reads OVHcloud's public stock data for the VPS-3 2027. When a location has it with Linux, it opens an issue, and GitHub emails the owner. Windows-only stock is ignored.

- **Test:** Actions > VPS-3 stock check > Run workflow, with "Send a test alert" ticked.
- **Stop:** Actions > VPS-3 stock check > "..." > Disable workflow.
- GitHub switches off scheduled runs after 60 days without activity in a public repository.
