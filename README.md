# GMAB Hetzner Quickfix

This quickfix updates the installed GMAB Hetzner provider to handle the Hetzner Cloud API's current server response format. Hetzner moved the region information from `server.datacenter.location.name` to `server.location.name`; older GMAB releases may still expect the removed `datacenter` field and fail with `KeyError: 'datacenter'` when listing servers.

The script changes only the installed `gmab/providers/hetzner.py` region lookup. It prefers `location.name`, falls back to the old `datacenter.location.name` field, and uses `unknown` if neither is present. Before changing the file, it creates a timestamped backup alongside it. Running the script again after the fix is safe and makes no further changes.

## Run

From this directory:

```bash
chmod +x quickfix-hetzner.sh
./quickfix-hetzner.sh
```

The script uses this directory's `.venv` when available. Otherwise, it tries to find `gmab` on `PATH` and uses the Python interpreter declared by that executable.

Then check the listing:

```bash
.venv/bin/gmab list -p hetzner
```

If GMAB is installed outside this project's `.venv`, use the corresponding `gmab` command to verify the result.

## Restore the backup

The script prints the backup filename when it makes a change. To restore it, copy that file back over the installed provider module. For example:

```bash
cp -p /path/to/hetzner.py.bak.YYYYMMDD-HHMMSS /path/to/hetzner.py
```

This is a local workaround in the Python environment, not an upstream GMAB release. Reinstalling or upgrading GMAB may overwrite the patched package file; run the script again if needed.
