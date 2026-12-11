function Invoke-XcmRpc
{
<#
    .SYNOPSIS
        Calls an XCM XML-RPC method and returns the converted result.

    .DESCRIPTION
        Builds an XML-RPC methodCall whose first parameter is the credential struct (Username, Password) from
        the current XCM session, followed by any extra parameters, and posts it to the XCM appliance. An XML-RPC
        fault, or a Status/Value result whose Status is not Success, becomes a terminating error. Request and
        response bodies are never logged because they contain passwords.

    .PARAMETER MethodName
        The XML-RPC method to call, for example job.get_all.

    .PARAMETER Parameter
        Extra method parameters that follow the credential struct, such as the JobInfo struct for job.create.

    .EXAMPLE
        Invoke-XcmRpc -MethodName 'job.get_all'

    .INPUTS
        None.

    .OUTPUTS
        System.Object

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.
        Private function of the XenServer.Conversion.Manager module

    .LINK
        https://docs.xenserver.com/en-us/xenserver/8/conversion-manager
#>
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([System.Object])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidatePattern('^[A-Za-z0-9_.]+$')]
        [string]$MethodName,
        [Parameter(Mandatory = $false)]
        [object[]]$Parameter
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = $MethodName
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
            $allParameters = [System.Collections.Generic.List[object]]::new()
            $allParameters.Add([ordered]@{
                Username = $script:XcmSession.Credential.UserName
                Password = $script:XcmSession.Credential.Password
            })
            if ($PSBoundParameters.ContainsKey('Parameter'))
            {
                foreach ($item in $Parameter)
                {
                    $allParameters.Add($item)
                }
            }
            $paramXml = foreach ($item in $allParameters)
            {
                '<param>{0}</param>' -f (ConvertTo-XcmXmlRpcValue -InputObject $item)
            }
            $body = '<?xml version="1.0"?><methodCall><methodName>{0}</methodName><params>{1}</params></methodCall>' -f $MethodName, ($paramXml -join '')
            $irmParams = @{
                Method = 'Post'
                Uri = $script:XcmSession.Uri
                Body = [System.Text.Encoding]::UTF8.GetBytes($body)
                ContentType = 'text/xml; charset=utf-8'
                ErrorAction = 'Stop'
            }
            $body = $null
            $paramXml = $null
            $useCallback = $false
            $previousCallback = $null
            if ($script:XcmSession.SkipCertificateCheck)
            {
                if ($PSVersionTable.PSEdition -eq 'Core')
                {
                    $irmParams['SkipCertificateCheck'] = $true
                }
                else
                {
                    $previousCallback = [System.Net.ServicePointManager]::ServerCertificateValidationCallback
                    [System.Net.ServicePointManager]::ServerCertificateValidationCallback = [XenServer.Conversion.Manager.CertificateBypass]::Callback
                    $useCallback = $true
                }
            }
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,POST $($script:XcmSession.Uri) (SkipCertificateCheck: $($script:XcmSession.SkipCertificateCheck)).")
            try
            {
                $response = Invoke-RestMethod @irmParams
            }
            finally
            {
                $irmParams['Body'] = $null
                if ($useCallback)
                {
                    [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $previousCallback
                }
            }
            $xml = if ($response -is [System.Xml.XmlDocument])
            {
                $response
            }
            else
            {
                [xml]$response
            }
            $faultNode = $xml.SelectSingleNode('/methodResponse/fault/value')
            $valueNode = $xml.SelectSingleNode('/methodResponse/params/param/value')
            if ($null -ne $faultNode)
            {
                $fault = ConvertFrom-XcmXmlRpcValue -Node $faultNode
                $errorRecord = [System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new(('XCM returned XML-RPC fault {0} for {1}: {2}' -f $fault.faultCode, $MethodName, $fault.faultString)),'XcmFault',[System.Management.Automation.ErrorCategory]::InvalidResult,$MethodName)
                $PSCmdlet.ThrowTerminatingError($errorRecord)
            }
            elseif ($null -eq $valueNode)
            {
                $errorRecord = [System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new(('XCM returned a response for {0} with no result value.' -f $MethodName)),'XcmInvalidResponse',[System.Management.Automation.ErrorCategory]::InvalidResult,$MethodName)
                $PSCmdlet.ThrowTerminatingError($errorRecord)
            }
            else
            {
                $result = ConvertFrom-XcmXmlRpcValue -Node $valueNode
                $isStatusResult = $result -is [System.Management.Automation.PSCustomObject] -and $null -ne $result.PSObject.Properties['Status']
                if ($isStatusResult -and $result.Status -ne 'Success')
                {
                    $errorRecord = [System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new(('XCM call {0} failed with status {1}: {2}' -f $MethodName, $result.Status, (@($result.ErrorDescription) -join ', '))),'XcmCallFailed',[System.Management.Automation.ErrorCategory]::InvalidResult,$MethodName)
                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }
                elseif ($isStatusResult)
                {
                    $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Call completed.")
                    $PSCmdlet.WriteObject($result.Value)
                }
                else
                {
                    $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Call completed.")
                    $PSCmdlet.WriteObject($result)
                }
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
