function Connect-XcmServer
{
<#
    .SYNOPSIS
        Connects to a XenServer Conversion Manager (XCM) virtual appliance.

    .DESCRIPTION
        Stores the XCM appliance address and the XenServer credential for the session, then checks them by
        calling job.get_all. The other XenServer.Conversion.Manager functions use this session. If the check fails, the session is
        cleared and a terminating error is raised.

    .PARAMETER ComputerName
        The IP address or host name of the XCM virtual appliance.

    .PARAMETER Credential
        The XenServer credential the XCM API expects in every call (the XCM API documentation uses root).

    .PARAMETER Port
        The HTTPS port of the XCM appliance. Defaults to 443.

    .PARAMETER SkipCertificateCheck
        Turns off TLS certificate validation for XCM requests, for appliances with a self-signed certificate.
        It applies only to this module's requests, and only while each request runs.

    .EXAMPLE
        PS C:\> Connect-XcmServer -ComputerName '10.0.0.50' -Credential (Get-Credential -UserName 'root' -Message 'XenServer') -SkipCertificateCheck

        Connects to the XCM appliance at 10.0.0.50, accepting its self-signed certificate.

    .INPUTS
        None.

    .OUTPUTS
        System.Management.Automation.PSCustomObject

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.

    .LINK
        https://docs.xenserver.com/en-us/xenserver/8/conversion-manager
#>
    [CmdletBinding(PositionalBinding = $false, HelpUri = 'https://docs.xenserver.com/en-us/xenserver/8/conversion-manager')]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ComputerName,
        [Parameter(Mandatory = $true)]
        [ValidateNotNull()]
        [System.Management.Automation.PSCredential]
        [System.Management.Automation.Credential()]
        $Credential,
        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 65535)]
        [int]$Port = 443,
        [Parameter(Mandatory = $false)]
        [switch]$SkipCertificateCheck
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = 'xcm.server.connect'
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
            $uri = [System.UriBuilder]::new('https', $ComputerName, $Port).Uri.AbsoluteUri
            $script:XcmSession = [pscustomobject]@{
                ComputerName = $ComputerName
                Uri = $uri
                Credential = $Credential
                SkipCertificateCheck = $SkipCertificateCheck.IsPresent
                ConnectedAt = [DateTime]::Now
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Checking connection to $uri as $($Credential.UserName).")
            $connected = $false
            try
            {
                $null = Invoke-XcmRpc -MethodName 'job.get_all'
                $connected = $true
            }
            finally
            {
                if (-not $connected)
                {
                    $script:XcmSession = $null
                }
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Connected to $uri.")
            $PSCmdlet.WriteObject([pscustomobject]@{
                PSTypeName = 'XenServer.Conversion.Manager.Session'
                ComputerName = $script:XcmSession.ComputerName
                Uri = $script:XcmSession.Uri
                UserName = $Credential.UserName
                SkipCertificateCheck = $script:XcmSession.SkipCertificateCheck
                ConnectedAt = $script:XcmSession.ConnectedAt
            })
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
