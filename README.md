# RES AI Control Plane Appliance

This repository defines the RES AI Control Plane appliance as reproducible infrastructure.

A fresh Ubuntu server should be recoverable by:

1. Installing Ubuntu
2. Cloning this repository
3. Running bootstrap scripts
4. Restoring secrets/state
5. Running verification

The repository defines the appliance.
Backups preserve private state.
Verification proves the rebuild.