# EL_SAHA --- Distributed Oracle Database Project

## Infrastructure Setup Log (Completed So Far)

**Course:** Master I --- Advanced Databases\
**Institution:** University of Science and Technology Mohamed Boudiaf
(USTO)\
**Database platform:** Oracle Database 10g Enterprise Edition\
**Virtualization platform:** Oracle VM VirtualBox\
**Document purpose:** Record the infrastructure and configuration work
completed before configuring remote database connections and database
links.



## 1. Project architecture

The project is being deployed as three independent Oracle database
sites. The physical Windows 11 computer is the **VirtualBox host only**;
it is not counted as an Oracle database site.

  --------------------------------------------------------------------------------
  Site             Virtual machine      Host-only IPv4 Database name Instance name
                   hostname                    address               
  ---------------- ---------------- ------------------ ------------- -------------
  Central          `SITE-CENTRAL`     `192.168.56.101` `ORCL`        `orcl`
  administration                                                     

  Care /           `SITE-SOINS`       `192.168.56.102` `ORCL`        `orcl`
  consultations                                                      

  Laboratory /     `SITE-LABO`        `192.168.56.103` `ORCL`        `orcl`
  pharmacy                                                           
  --------------------------------------------------------------------------------

Each virtual machine runs Windows 10 (32-bit) and has Oracle Database
10g Enterprise Edition installed.

### Intended functional distribution

-   **SITE_CENTRAL:** administration, identity, security and billing.
-   **SITE_SOINS:** consultations and hospitalizations.
-   **SITE_LABO:** laboratory and pharmacy.

The functional distribution is the planned organization of the sites.
The distributed schemas and database objects have not yet been
configured.



## 2. VirtualBox network configuration

A shared **Host-Only** network was created in VirtualBox so that the
three virtual machines can communicate directly with one another.

-   Network: `192.168.56.0/24`
-   Host-Only network: VirtualBox Host-Only Ethernet network
-   DHCP: disabled
-   Host-Only addresses assigned manually:
    -   `SITE-CENTRAL`: `192.168.56.101`
    -   `SITE-SOINS`: `192.168.56.102`
    -   `SITE-LABO`: `192.168.56.103`

Each virtual machine has two network adapters:

1.  **Adapter 1 --- NAT:** provides internet access to the guest
    operating system.
2.  **Adapter 2 --- Host-Only:** provides communication between the
    three Oracle sites and the host.

The Host-Only adapter uses subnet mask `255.255.255.0`. Its default
gateway and DNS fields were left blank. The NAT adapter obtains its
network configuration automatically.

### Connectivity test

Windows Firewall initially prevented ICMP echo requests, so ping tests
were unsuccessful. An inbound firewall rule allowing ICMPv4 echo
requests was added on the virtual machines using an Administrator
Command Prompt:

``` bat
netsh advfirewall firewall add rule name="Allow ICMPv4 Echo Request" protocol=icmpv4:8,any dir=in action=allow
```

After adding the rule, the virtual machines were able to ping one
another over the Host-Only network.



## 3. Oracle installation and cloned database preparation

Oracle Database 10g Enterprise Edition is installed on all three virtual
machines.

**Oracle version:** `10.2.0.3.0`\
**Oracle Home:**

``` text
C:\oracle\product\10.2.0\db_1
```

The three virtual machines were created from a common Windows 10 virtual
machine containing the Oracle installation and database.

Initially, the cloned databases had the same database identity:

-   `DB_NAME`: `ORCL`
-   `INSTANCE_NAME`: `orcl`
-   `SERVICE_NAMES`: `orcl`
-   Initial `DBID`: `1776818890`

Because the databases are intended to operate as independent sites, the
duplicate DBIDs on the clones needed to be changed.

### 3.1 Changing the DBID of the cloned databases

Before modifying the cloned databases, powered-off VirtualBox snapshots
were taken:

-   `SITE-SOINS`: `Before_DBID_Change`
-   `SITE-LABO`: `Before_DBID_Change`

Oracle's **DBNEWID (`nid`)** utility was then used on the SOINS and LABO
databases. The database name was kept as `ORCL`; only the DBID was
changed.

The procedure used on each cloned database was:

1.  Connect locally as SYSDBA.
2.  Shut down the database.
3.  Start the database in MOUNT mode.
4.  Run `nid TARGET=/` from the Oracle `bin` directory.
5.  Confirm the DBID change.
6.  Mount the database again if necessary.
7.  Open it with `RESETLOGS`.

Commands used:

``` sql
sqlplus / as sysdba

SHUTDOWN IMMEDIATE;
STARTUP MOUNT;
EXIT;
```

Then, from an Administrator Command Prompt:

``` bat
cd /d C:\oracle\product\10.2.0\db_1\bin
nid TARGET=/
```

After DBNEWID completed successfully:

``` sql
sqlplus / as sysdba

STARTUP MOUNT;
ALTER DATABASE OPEN RESETLOGS;
```

The resulting database identities were verified.

### 3.2 Final database identities

  Site           DB_NAME   INSTANCE_NAME             DBID Database status
  -------------- --------- --------------- -------------- -----------------
  SITE-CENTRAL   `ORCL`    `orcl`            `1776818890` READ WRITE
  SITE-SOINS     `ORCL`    `orcl`            `1776945790` READ WRITE
  SITE-LABO      `ORCL`    `orcl`            `1776936057` READ WRITE

The three databases now have different DBIDs and were verified as open
in `READ WRITE` mode.

**Important:** DBNEWID changes the database identity. Backups and
archived redo logs associated with the old DBID must not be treated as
interchangeable with those of the database after the change. The
pre-change VirtualBox snapshots were retained as rollback points.



## 4. Oracle Listener configuration

The Oracle Listener is required to accept incoming Oracle Net
connections from the other sites.

The listener configuration file is located at:

``` text
C:\oracle\product\10.2.0\db_1\network\admin\listener.ora
```

The original configuration contained the old hostname `win10` in its TCP
address. After the virtual machines were renamed, that hostname was no
longer appropriate for the new configuration.

The TCP listener address was therefore changed on each virtual machine
to its Host-Only IP address. The existing IPC and external procedure
(`PLSExtProc`) entries were preserved.

### 4.1 Listener TCP endpoints

  Site           Listener protocol   Listener host          Port
  -------------- ------------------- ------------------ --------
  SITE-CENTRAL   TCP                 `192.168.56.101`     `1521`
  SITE-SOINS     TCP                 `192.168.56.102`     `1521`
  SITE-LABO      TCP                 `192.168.56.103`     `1521`

The Windows listener service used on each virtual machine is:

``` text
OracleOraDb10g_home1TNSListener
```

The listener service was started with:

``` bat
net start OracleOraDb10g_home1TNSListener
```

### 4.2 Listener verification

The listener status was checked with:

``` bat
lsnrctl status
```

The listener was successfully started on all three virtual machines. The
TCP endpoints correspond to the correct Host-Only IP addresses.

The database service registration was also checked. The `orcl` service
is registered with the listeners on SOINS and LABO. On CENTRAL, dynamic
registration was refreshed from the database instance using:

``` sql
ALTER SYSTEM REGISTER;
```

The listener status was then checked again.

**Result so far:** all three Oracle listeners are running and reachable
on their configured TCP endpoints. The listener/service registration
check is the latest completed infrastructure milestone.


## 6. configure tnsnames.ora
open notepad as admin

navigate to 
``` text
oracle\10.0.2\dba_1\network\ADMIN\tnsnames.ora
```
save a copy for fall back then replace the content with
```text
# tnsnames.ora Network Configuration File: C:\oracle\product\10.2.0\db_1\network\admin\tnsnames.ora
# Generated by Oracle configuration tools.

ORCL =
  (DESCRIPTION =
    (ADDRESS = (PROTOCOL = TCP)(HOST = win10)(PORT = 1521))
    (CONNECT_DATA =
      (SERVER = DEDICATED)
      (SERVICE_NAME = orcl)
    )
  )

EXTPROC_CONNECTION_DATA =
  (DESCRIPTION =
    (ADDRESS_LIST =
      (ADDRESS = (PROTOCOL = IPC)(KEY = EXTPROC1))
    )
    (CONNECT_DATA =
      (SID = PLSExtProc)
      (PRESENTATION = RO)
    )
  )

CENTRAL_DB =
  (DESCRIPTION =
    (ADDRESS = (PROTOCOL = TCP)(HOST = 192.168.56.101)(PORT = 1521))
    (CONNECT_DATA =
      (SERVER = DEDICATED)
      (SERVICE_NAME = ORCL)
    )
  )

SOINS_DB =
  (DESCRIPTION =
    (ADDRESS = (PROTOCOL = TCP)(HOST = 192.168.56.102)(PORT = 1521))
    (CONNECT_DATA =
      (SERVER = DEDICATED)
      (SERVICE_NAME = ORCL)
    )
  )

LABO_DB =
  (DESCRIPTION =
    (ADDRESS = (PROTOCOL = TCP)(HOST = 192.168.56.103)(PORT = 1521))
    (CONNECT_DATA =
      (SERVER = DEDICATED)
      (SERVICE_NAME = ORCL)
    )
  )
```
save file.
## 7. Next steps

The next stage is Oracle Net configuration and distributed database
communication.

1.  Configure `tnsnames.ora` on the three virtual machines with an alias
    for each site.
2.  Verify name resolution with `tnsping`.
3.  Test remote connections using SQL\*Plus.
4.  Configure distinct Oracle service names for the three sites, as
    required by the project architecture, and verify their registration.
5.  Create remote database accounts with only the privileges needed by
    the project.
6.  Create private database links between the sites.
7.  Create the required synonyms and reconstruction views.
8.  Implement and test distributed queries, joins and controlled
    updates.
9.  Perform availability and recovery tests.



## 8. Important distinction for the final report

At this stage, the **virtual infrastructure, database identity
separation and listener setup** have been completed.

The distributed database itself is **not yet fully implemented**: remote
aliases, remote SQL\*Plus tests, role-specific services, database links,
distributed views/queries and recovery tests remain to be done. These
should only be described as completed in the final report after they
have actually been configured and tested.

## 9. SQL Developer Connection Issue — Timezone Region Not Found
### 9.1 Error encountered
While attempting to connect to the SITE-SOINS database through SQL Developer, the following error appeared:
ORA-01882: timezone region not found


The Oracle database was running, and the listener was active. However, SQL Developer could not establish the connection because of a timezone compatibility issue between the older Oracle 10g database and the JDBC driver used by the newer SQL Developer version.
### 9.2 Diagnostic information collected
The following queries were executed on SITE-SOINS using SQL*Plus:
SELECT * FROM V$TIMEZONE_FILE;

SELECT DBTIMEZONE, SESSIONTIMEZONE
FROM DUAL;


The results showed:
Parameter	Result
Timezone file	timezlrg.dat
Timezone file version	4
Session timezone	+00:00
Windows host timezone	UTC+1 (West Central Africa)

These results helped identify a possible timezone compatibility issue.
### 9.3 Proposed solution — SQL Developer configuration
A client-side workaround was proposed to make the JDBC driver use a numeric timezone offset instead of a timezone region.

Steps:
1. Close SQL Developer.
2. Locate the sqldeveloper.conf configuration file, usually found inside the SQL Developer installation directory under sqldeveloper\bin.
3. Open the file with a text editor.
4. Add the following line:
AddVMOption -Doracle.jdbc.timezoneAsRegion=false


5. Save the file.
6. Restart SQL Developer and try connecting to SITE-SOINS again.
This modification affects SQL Developer's JDBC connection behavior only. It does not modify the Oracle database configuration or timezone settings.
