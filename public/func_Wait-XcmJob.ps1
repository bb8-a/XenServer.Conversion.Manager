function Wait-XcmJob
{
<#
    .SYNOPSIS
        Waits for XenServer Conversion Manager (XCM) conversion jobs to finish.

    .DESCRIPTION
        Polls Get-XcmJob for each source VM UUID until its PercentComplete reaches 100, showing a progress bar,
        then outputs the finished job. If a job can't be found, or doesn't finish within -TimeoutMinutes, a
        non-terminating error is written and the next job is checked.

    .PARAMETER SourceVmUUID
        The source VM UUIDs of the jobs to wait for. Accepts pipeline input from Get-XcmJob and New-XcmJob.

    .PARAMETER IntervalSeconds
        How often to poll XCM, in seconds. Defaults to 15.

    .PARAMETER TimeoutMinutes
        How long to wait for each job before giving up, in minutes. Defaults to 240.

    .EXAMPLE
        PS C:\> Get-XcmJob -SourceVmName 'web01' | Wait-XcmJob

        Waits for the web01 conversion to finish.

    .EXAMPLE
        PS C:\> Get-XcmJob -SourceVmName 'web01' | New-XcmJob | Wait-XcmJob -IntervalSeconds 30

        Replays the web01 conversion and waits for it, polling every 30 seconds.

    .INPUTS
        System.String

    .OUTPUTS
        System.Management.Automation.PSCustomObject

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.
        Completion is judged only by PercentComplete, so a job that fails without reaching 100 is reported when the timeout runs out. If XCM lists more than one job for the same source VM (for example the original XenCenter job and its replay), the last one listed is used, so clear old records with Clear-XcmJob before replaying.

    .LINK
        https://docs.xenserver.com/en-us/xenserver/8/conversion-manager
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://docs.xenserver.com/en-us/xenserver/8/conversion-manager')]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidateNotNullOrEmpty()]
        [string[]]$SourceVmUUID,
        [Parameter(Mandatory = $false)]
        [ValidateRange(5, 3600)]
        [int]$IntervalSeconds = 15,
        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 10080)]
        [int]$TimeoutMinutes = 240
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = 'xcm.job.wait'
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            $activityId = 0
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
            foreach ($uuid in $SourceVmUUID)
            {
                $activityId++
                $deadline = [DateTime]::Now.AddMinutes($TimeoutMinutes)
                $progress = [System.Management.Automation.ProgressRecord]::new($activityId, 'Waiting for XCM conversion job', ('Source VM {0}' -f $uuid))
                $finished = $false
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Waiting for job $uuid (timeout $TimeoutMinutes min).")
                while (-not $finished)
                {
                    $job = $null
                    foreach ($candidate in (Get-XcmJob))
                    {
                        if ($candidate.SourceVmUUID -eq $uuid)
                        {
                            $job = $candidate
                        }
                    }
                    if ($null -eq $job)
                    {
                        $errorRecord = [System.Management.Automation.ErrorRecord]::new([System.Management.Automation.ItemNotFoundException]::new(('No XCM job was found for source VM {0}.' -f $uuid)),'XcmJobNotFound',[System.Management.Automation.ErrorCategory]::ObjectNotFound,$uuid)
                        $PSCmdlet.WriteError($errorRecord)
                        $finished = $true
                    }
                    elseif ($job.Status -eq 'Completed')
                    {
                        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Job for $($job.SourceVmName) completed.")
                        $PSCmdlet.WriteObject($job)
                        $finished = $true
                    }
                    elseif ([DateTime]::Now -ge $deadline)
                    {
                        $errorRecord = [System.Management.Automation.ErrorRecord]::new([System.TimeoutException]::new(('The XCM job for {0} did not finish within {1} minutes (last PercentComplete: {2}).' -f $job.SourceVmName, $TimeoutMinutes, $job.PercentComplete)),'XcmJobTimeout',[System.Management.Automation.ErrorCategory]::OperationTimeout,$job)
                        $PSCmdlet.WriteError($errorRecord)
                        $finished = $true
                    }
                    else
                    {
                        $progress.StatusDescription = '{0}: {1}% complete' -f $job.SourceVmName, $job.PercentComplete
                        $progress.PercentComplete = if ($null -eq $job.PercentComplete)
                        {
                            -1
                        }
                        else
                        {
                            [int][System.Math]::Max(0, [System.Math]::Min(100, [long]$job.PercentComplete))
                        }
                        $PSCmdlet.WriteProgress($progress)
                        Start-Sleep -Seconds $IntervalSeconds
                    }
                }
                $progress.RecordType = [System.Management.Automation.ProgressRecordType]::Completed
                $PSCmdlet.WriteProgress($progress)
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
