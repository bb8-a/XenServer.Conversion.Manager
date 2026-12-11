function Clear-XcmJob
{
<#
    .SYNOPSIS
        Clears all conversion job records on the XenServer Conversion Manager (XCM) appliance.

    .DESCRIPTION
        Calls job.clear, which removes every conversion job record from the XCM appliance. Because this can't
        be undone, it asks for confirmation unless you pass -Confirm:$false.

    .EXAMPLE
        PS C:\> Clear-XcmJob

        Asks for confirmation, then clears all job records.

    .EXAMPLE
        PS C:\> Clear-XcmJob -Confirm:$false

        Clears all job records without asking.

    .INPUTS
        None.

    .OUTPUTS
      None.

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        https://docs.xenserver.com/en-us/xenserver/8/conversion-manager
#>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High', PositionalBinding = $false, HelpUri = 'https://docs.xenserver.com/en-us/xenserver/8/conversion-manager')]
    [OutputType([System.Void])]
    param()
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = 'xcm.job.clear'
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            if ($null -eq $script:XcmSession)
            {
                $errorRecord = [System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new('Not connected to an XCM appliance. Run Connect-XcmServer first.'),'XcmNotConnected',[System.Management.Automation.ErrorCategory]::ConnectionError,$null)
                $PSCmdlet.ThrowTerminatingError($errorRecord)
            }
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
            if ($PSCmdlet.ShouldProcess($script:XcmSession.ComputerName, 'Clear all XCM conversion job records'))
            {
                $null = Invoke-XcmRpc -MethodName 'job.clear'
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Cleared all job records on $($script:XcmSession.ComputerName).")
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
