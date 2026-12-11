function Get-XcmJob
{
<#
    .SYNOPSIS
        Gets the conversion jobs on the XenServer Conversion Manager (XCM) appliance.

    .DESCRIPTION
        Calls job.get_all and outputs one object per conversion job with the source VM name and UUID, the
        source host, PercentComplete, a Status worked out from PercentComplete, the full JobInfo struct (which
        New-XcmJob can replay) and the raw job record. Password members come back as SecureString.

    .PARAMETER SourceVmName
        Only return jobs whose source VM name matches one of these names. Wildcards are supported.

    .EXAMPLE
        PS C:\> Get-XcmJob

        Lists every conversion job on the connected XCM appliance.

    .EXAMPLE
        PS C:\> Get-XcmJob -SourceVmName 'web*' | Select-Object -Property SourceVmName, PercentComplete, Status

        Shows the progress of the jobs for VMs whose names start with web.

    .INPUTS
        None.

    .OUTPUTS
        System.Management.Automation.PSCustomObject

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.
        Status is based only on PercentComplete: Completed at 100, InProgress below 100, Unknown when XCM doesn't report it.

    .LINK
        https://docs.xenserver.com/en-us/xenserver/8/conversion-manager
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://docs.xenserver.com/en-us/xenserver/8/conversion-manager')]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [SupportsWildcards()]
        [string[]]$SourceVmName
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = 'xcm.job.get_all'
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
            $result = Invoke-XcmRpc -MethodName 'job.get_all'
            $jobs = if ($null -eq $result)
            {
                @()
            }
            else
            {
                @($result)
            }
            $selectedJobs = if ($PSBoundParameters.ContainsKey('SourceVmName'))
            {
                foreach ($candidate in $jobs)
                {
                    $isMatch = $false
                    foreach ($pattern in $SourceVmName)
                    {
                        if ([string]$candidate.JobInfo.SourceVmName -like $pattern)
                        {
                            $isMatch = $true
                        }
                    }
                    if ($isMatch)
                    {
                        $candidate
                    }
                }
            }
            else
            {
                $jobs
            }
            $outputCount = 0
            foreach ($job in $selectedJobs)
            {
                $outputCount++
                $PSCmdlet.WriteObject([pscustomobject]@{
                    PSTypeName = 'XenServer.Conversion.Manager.Job'
                    SourceVmName = $job.JobInfo.SourceVmName
                    SourceVmUUID = $job.JobInfo.SourceVmUUID
                    SourceHostname = $job.JobInfo.Source.Hostname
                    PercentComplete = $job.PercentComplete
                    Status = if ($null -eq $job.PercentComplete)
                    {
                        'Unknown'
                    }
                    elseif ($job.PercentComplete -ge 100)
                    {
                        'Completed'
                    }
                    else
                    {
                        'InProgress'
                    }
                    JobInfo = $job.JobInfo
                    Raw = $job
                })
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Output $outputCount of $($jobs.Count) jobs.")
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
