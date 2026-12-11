function Disconnect-XcmServer
{
<#
    .SYNOPSIS
        Disconnects from the XenServer Conversion Manager (XCM) appliance.

    .DESCRIPTION
        Clears the XCM session, including the stored XenServer credential, from module scope. XCM's XML-RPC API
        has no server-side session, so nothing is sent to the appliance. If there is no session, a
        non-terminating error is written.

    .EXAMPLE
        PS C:\> Disconnect-XcmServer

    .INPUTS
        None.

    .OUTPUTS
        None.

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        https://docs.xenserver.com/en-us/xenserver/8/conversion-manager
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://docs.xenserver.com/en-us/xenserver/8/conversion-manager')]
    [OutputType([System.Void])]
    param()
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = 'xcm.server.disconnect'
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            # No setup needed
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
            if ($null -eq $script:XcmSession)
            {
                $errorRecord = [System.Management.Automation.ErrorRecord]::new(
                    [System.InvalidOperationException]::new('There is no XCM session to disconnect.'),
                    'XcmNotConnected',
                    [System.Management.Automation.ErrorCategory]::ConnectionError,
                    $null
                )
                $PSCmdlet.WriteError($errorRecord)
            }
            else
            {
                $computerName = $script:XcmSession.ComputerName
                $script:XcmSession = $null
                $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Disconnected from $computerName.")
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
