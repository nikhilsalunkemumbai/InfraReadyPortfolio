# Disaster Recovery Runbook for Core Application

## Incident: Database Failure

### Objective
Restore core application database service within 4 hours.

### Prerequisites
- Access to backup storage
- Access to recovery environment
- Database credentials

### Steps

1. **Verify Database Outage**
   - Check application status page.
   - Attempt direct connection to database.
   - Confirm outage with monitoring team.

2. **Isolate Production Environment**
   - Disconnect production application servers from database.
   - Route traffic to maintenance page.

3. **Prepare Recovery Environment**
   - Provision new database server in DR zone (if necessary).
   - Ensure network connectivity to backup storage.

4. **Restore Database from Latest Backup**
   - Mount latest full backup from `backup_storage_path`.
   - Execute database restore command: `restore-db --source %BACKUP_FILE% --target %DR_DB_SERVER%`
   - Verify database integrity after restore.

5. **Update Application Configuration**
   - Change application database connection strings to point to `DR_DB_SERVER`.

6. **Test Application Connectivity**
   - Deploy test application instance.
   - Verify data access and application functionality.

7. **Failover Application to DR Environment**
   - Redirect production traffic to DR application servers.

8. **Monitor and Validate**
   - Continuously monitor DR environment for stability.
   - Perform post-recovery checks.

## Dependencies
- `backup_storage_path`: Path to primary backup storage.
- `DR_DB_SERVER`: IP/hostname of the disaster recovery database server.
- `BACKUP_FILE`: Name of the latest full backup file.