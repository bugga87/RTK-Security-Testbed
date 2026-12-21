# Backup and recovery

[Русский](../ru/BACKUP.md)

A VM snapshot is not an independent backup. Shut down the guest OS normally before exporting. Store backups separately from the working disk and record the hypervisor version and archive checksum. Verify recovery in a separate VM. Do not publish images containing restricted data or separately licensed components. The transfer procedure has not yet been independently validated.
