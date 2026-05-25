# update-ca-bundle

RouterOS 7.x script for downloading and importing the CA certificate bundle from:

https://curl.se/ca/cacert.pem

## What it does

- Renames an existing `cacert.pem` file to `old_cacert.pem` before downloading a new bundle.
- Downloads the current CA bundle from curl.se with `check-certificate=no`.
- Waits 12 seconds after `/tool fetch` to allow the download to complete.
- Verifies that `cacert.pem` exists and is larger than 5000 bytes.
- Imports the downloaded file into RouterOS certificates as trusted certificates.
- Restores `old_cacert.pem` back to `cacert.pem` if the download or import fails.
- Keeps the downloaded `cacert.pem` file in the RouterOS Files list after import.
- Creates or updates a scheduler named `update-ca-bundle-auto` to run every 4 weeks at 03:15.

## Install

Import the script file on the router:

```routeros
/import file-name=update-ca-bundle.rsc
```

Or paste the contents of `update-ca-bundle.rsc` directly into the RouterOS Terminal.

## Run manually

```routeros
/system script run update-ca-bundle
```

## Scheduler

The installer creates or updates this scheduler:

```routeros
update-ca-bundle-auto
```

It runs every 4 weeks:

```routeros
/system script run update-ca-bundle
```

## Notes

The script intentionally leaves `cacert.pem` in the Files list after import. The previous bundle is kept as `old_cacert.pem` unless a later run replaces it with a newer backup.
