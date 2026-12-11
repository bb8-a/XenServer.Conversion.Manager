function New-XcmJob
{
<#
    .SYNOPSIS
        Creates a conversion job on the XenServer Conversion Manager (XCM) appliance.

    .DESCRIPTION
        Calls job.create with a JobInfo struct. Either build the struct from parameters (the New parameter set),
        or pipe in a job from Get-XcmJob, or its JobInfo, to replay a conversion that was first started in
        XenCenter (the FromJob parameter set). Passwords are sent as SecureString until the request body is
        built.

    .PARAMETER InputObject
        A job from Get-XcmJob, or a JobInfo struct (PSCustomObject or hashtable), to replay.

    .PARAMETER ServerType
        The XCM source server type number (Source.ServerType in the API).

    .PARAMETER SourceHostname
        The VMware ESXi or vCenter host name or IP address that holds the source VM.

    .PARAMETER SourceCredential
        The credential for the VMware source server.

    .PARAMETER SourceVmUUID
        The UUID of the source VM in VMware.

    .PARAMETER SourceVmName
        The name of the source VM in VMware.

    .PARAMETER SRUuid
        The UUID of the XenServer storage repository to import the VM into.

    .PARAMETER NetworkMapping
        Maps VMware network names to XenServer network UUIDs, for example @{ 'VM Network' = '<network UUID>' }.

    .PARAMETER PreserveMAC
        Keep the source VM's MAC addresses.

    .PARAMETER WinVmToolsSha256
        The SHA-256 hash of the XenServer VM Tools for Windows package XCM should install.

    .PARAMETER RemoveVTPM
        Remove the source VM's vTPM during conversion.

    .PARAMETER TemplateUUID
        The UUID of the XenServer template to base the new VM on.

    .PARAMETER HasVendorDevice
        Give the new VM the XenServer vendor device (used for Windows Update driver delivery).

    .EXAMPLE
        PS C:\> Get-XcmJob -SourceVmName 'web01' | New-XcmJob

        Replays the conversion job for web01 that was first started in XenCenter.

    .EXAMPLE
        PS C:\> New-XcmJob -ServerType 1 -SourceHostname 'vcenter.contoso.local' -SourceCredential $vmwareCredential -SourceVmUUID '<VM UUID>' -SourceVmName 'web02' -SRUuid '<SR UUID>' -NetworkMapping @{ 'VM Network' = '<network UUID>' } -PreserveMAC

        Creates a conversion job for web02 from parameters.

    .INPUTS
        System.Management.Automation.PSCustomObject

    .OUTPUTS
        System.Management.Automation.PSCustomObject

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        https://docs.xenserver.com/en-us/xenserver/8/conversion-manager
#>
    [CmdletBinding(DefaultParameterSetName = 'New', SupportsShouldProcess = $true, ConfirmImpact = 'Medium', PositionalBinding = $false, HelpUri = 'https://docs.xenserver.com/en-us/xenserver/8/conversion-manager')]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'FromJob')]
        [ValidateNotNull()]
        [object]$InputObject,
        [Parameter(Mandatory = $true, ParameterSetName = 'New')]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$ServerType,
        [Parameter(Mandatory = $true, ParameterSetName = 'New')]
        [ValidateNotNullOrEmpty()]
        [string]$SourceHostname,
        [Parameter(Mandatory = $true, ParameterSetName = 'New')]
        [ValidateNotNull()]
        [System.Management.Automation.PSCredential]
        [System.Management.Automation.Credential()]
        $SourceCredential,
        [Parameter(Mandatory = $true, ParameterSetName = 'New')]
        [ValidateNotNullOrEmpty()]
        [string]$SourceVmUUID,
        [Parameter(Mandatory = $true, ParameterSetName = 'New')]
        [ValidateNotNullOrEmpty()]
        [string]$SourceVmName,
        [Parameter(Mandatory = $true, ParameterSetName = 'New')]
        [ValidateNotNullOrEmpty()]
        [string]$SRUuid,
        [Parameter(Mandatory = $false, ParameterSetName = 'New')]
        [ValidateNotNull()]
        [hashtable]$NetworkMapping,
        [Parameter(Mandatory = $false, ParameterSetName = 'New')]
        [switch]$PreserveMAC,
        [Parameter(Mandatory = $false, ParameterSetName = 'New')]
        [ValidatePattern('^[A-Fa-f0-9]{64}$')]
        [string]$WinVmToolsSha256,
        [Parameter(Mandatory = $false, ParameterSetName = 'New')]
        [switch]$RemoveVTPM,
        [Parameter(Mandatory = $false, ParameterSetName = 'New')]
        [ValidateNotNullOrEmpty()]
        [string]$TemplateUUID,
        [Parameter(Mandatory = $false, ParameterSetName = 'New')]
        [switch]$HasVendorDevice
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = 'xcm.job.create'
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            # No setup needed; Invoke-XcmRpc checks the session
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
        finally
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,End begin block ($($sw.ElapsedMilliseconds) ms).")
        }
    }
    process
    {
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start process block.")
        try
        {
            $jobInfo = if ($PSCmdlet.ParameterSetName -eq 'FromJob')
            {
                if ($InputObject -is [System.Management.Automation.PSCustomObject] -and $null -ne $InputObject.PSObject.Properties['JobInfo'])
                {
                    $InputObject.JobInfo
                }
                else
                {
                    $InputObject
                }
            }
            else
            {
                $newJobInfo = [ordered]@{
                    Source  = [ordered]@{
                        ServerType = $ServerType
                        Hostname = $SourceHostname
                        Username = $SourceCredential.UserName
                        Password = $SourceCredential.Password
                    }
                    SourceVmUUID = $SourceVmUUID
                    SourceVmName = $SourceVmName
                    ImportInfo = [ordered]@{
                        SRuuid = $SRUuid
                    }
                    NetworkMappings = if ($PSBoundParameters.ContainsKey('NetworkMapping'))
                    {
                        $NetworkMapping
                    }
                    else
                    {
                        [ordered]@{}
                    }
                    PreserveMAC = $PreserveMAC.IsPresent
                    RemoveVTPM = $RemoveVTPM.IsPresent
                    HasVendorDevice = $HasVendorDevice.IsPresent
                }
                if ($PSBoundParameters.ContainsKey('WinVmToolsSha256'))
                {
                    $newJobInfo['WinVmToolsSha256'] = $WinVmToolsSha256
                }
                if ($PSBoundParameters.ContainsKey('TemplateUUID'))
                {
                    $newJobInfo['TemplateUUID'] = $TemplateUUID
                }
                $newJobInfo
            }
            if ($null -eq $jobInfo -or $null -eq $jobInfo.SourceVmName)
            {
                $errorRecord = [System.Management.Automation.ErrorRecord]::new([System.ArgumentException]::new('The input has no JobInfo with a SourceVmName. Pipe a job from Get-XcmJob or a JobInfo struct.'),'XcmInvalidJobInfo',[System.Management.Automation.ErrorCategory]::InvalidArgument,$InputObject)
                $PSCmdlet.WriteError($errorRecord)
            }
            elseif ($PSCmdlet.ShouldProcess($jobInfo.SourceVmName, 'Create XCM conversion job'))
            {
                $result = Invoke-XcmRpc -MethodName 'job.create' -Parameter $jobInfo
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Created conversion job for $($jobInfo.SourceVmName).")
                $PSCmdlet.WriteObject([pscustomobject]@{
                    PSTypeName = 'XenServer.Conversion.Manager.JobCreated'
                    SourceVmName = $jobInfo.SourceVmName
                    SourceVmUUID = $jobInfo.SourceVmUUID
                    Result = $result
                })
            }
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
        finally
        {
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,End process block ($($sw.ElapsedMilliseconds) ms).")
        }
    }
    end
    {
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start end block.")
        try
        {
            # Nothing to clean up
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
        finally
        {
            $sw.Stop()
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,End $cmdName ($($sw.ElapsedMilliseconds) ms).")
        }
    }
}
