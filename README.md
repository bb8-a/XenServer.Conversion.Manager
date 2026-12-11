# XenServer.Conversion.Manager

PowerShell functions for the [XenServer Conversion Manager](https://docs.xenserver.com/en-us/xenserver/8/conversion-manager) (XCM) virtual appliance's XML-RPC API. Connect to an XCM appliance, list conversion jobs and their progress, replay or create conversion jobs, wait for them to finish and clear job records, so you can run VMware-to-XenServer conversions from a script instead of the XenCenter wizard.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7.x (Windows, macOS or Linux)
- A XenServer Conversion Manager virtual appliance you can reach over HTTPS
- The XenServer credentials the XCM API expects (the XCM documentation uses `root`)

## Installation

Copy the `XenServer.Conversion.Manager` folder into one of the folders in `$env:PSModulePath`, or import it from where it is:

```powershell
Import-Module C:\_psmodules\XenServer.Conversion.Manager\XenServer.Conversion.Manager.psd1
```

## Quick start

```powershell
# Connect (use -SkipCertificateCheck if the appliance has a self-signed certificate)
$xsCredential = Get-Credential -UserName 'root' -Message 'XenServer'
Connect-XcmServer -ComputerName '10.0.0.50' -Credential $xsCredential -SkipCertificateCheck

# List jobs and their progress
Get-XcmJob | Select-Object -Property SourceVmName, PercentComplete, Status

# Replay a job that was first started in XenCenter, then wait for it
Get-XcmJob -SourceVmName 'web01' | New-XcmJob | Wait-XcmJob

# Clean up
Clear-XcmJob
Disconnect-XcmServer
```

## Functions

| Function | XCM method | What it does |
| --- | --- | --- |
| `Connect-XcmServer` | `job.get_all` | Stores the appliance address and XenServer credential for the session, and checks them with a test call. |
| `Disconnect-XcmServer` | | Clears the session and stored credential. Nothing is sent to the appliance. |
| `Get-XcmJob` | `job.get_all` | Lists conversion jobs with source VM name and UUID, source host, `PercentComplete`, `Status`, the full `JobInfo` and the raw record. Filter with `-SourceVmName` (wildcards supported). |
| `New-XcmJob` | `job.create` | Creates a conversion job, either from a job piped in from `Get-XcmJob` (replay) or from parameters. Supports `-WhatIf` and `-Confirm`. |
| `Wait-XcmJob` | `job.get_all` | Polls jobs by source VM UUID until `PercentComplete` reaches 100, with a progress bar. `-IntervalSeconds` (default 15) and `-TimeoutMinutes` (default 240). |
| `Clear-XcmJob` | `job.clear` | Removes all job records from the appliance. Asks for confirmation unless you pass `-Confirm:$false`. |

Run `Get-Help <function> -Full` for every parameter and more examples.

## Creating a job from parameters

```powershell
$vmwareCredential = Get-Credential -Message 'VMware source'
New-XcmJob -ServerType 1 `
    -SourceHostname 'vcenter.contoso.local' `
    -SourceCredential $vmwareCredential `
    -SourceVmUUID '<VMware VM UUID>' `
    -SourceVmName 'web02' `
    -SRUuid '<XenServer SR UUID>' `
    -NetworkMapping @{ 'VM Network' = '<XenServer network UUID>' } `
    -PreserveMAC
```

`-ServerType` takes the number XCM uses for the source server type. The values aren't documented, so the easiest way to find yours is to start one conversion in XenCenter and look at `(Get-XcmJob)[0].JobInfo.Source.ServerType`.

## Replaying a XenCenter conversion

This follows the workflow in the XCM API usage notes:

1. Clear old records: `Clear-XcmJob`
2. Start one conversion in XenCenter.
3. Replay it from PowerShell: `Get-XcmJob -SourceVmName '<vm>' | New-XcmJob`
4. Follow progress: `Get-XcmJob -SourceVmName '<vm>' | Wait-XcmJob`

Clearing first matters, because if XCM lists more than one job for the same source VM, `Wait-XcmJob` uses the last one listed.

## Security notes

- The XenServer credential is kept in memory as a `PSCredential` for the session only. It's never written to disk.
- XCM's API takes passwords as plain text inside the HTTPS request body. The module converts them from `SecureString` only when it builds the request.
- `Password` members in XCM replies, such as `JobInfo.Source.Password`, are returned as `SecureString`.
- Request and response bodies are never written to the verbose stream, because they contain passwords.
- `-SkipCertificateCheck` turns off certificate validation for this module's requests only, and only while each request runs. Use it only for appliances with a self-signed certificate on a network you trust.

## Logging

Every function writes verbose messages in the format `timestamp,Name,Level,Message`, where `Name` is the XCM method or the function name and `Level` is `Information` or `Success`. Add `-Verbose` to any call to see them.

## Known limitations

- Built from the XCM API usage notes, which document only `job.clear`, `job.get_all` and `job.create`.
- `Status` and `Wait-XcmJob` are based only on `PercentComplete`. A job that fails without reaching 100% is reported when the timeout runs out.
- The module assumes `job.get_all` returns a list of jobs, each with `JobInfo` and `PercentComplete` at the top level. If your appliance returns a different shape, the full reply for each job is in its `Raw` property.

## License

MIT. See [LICENSE](LICENSE).
