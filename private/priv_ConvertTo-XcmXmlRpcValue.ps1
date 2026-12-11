function ConvertTo-XcmXmlRpcValue
{
<#
    .SYNOPSIS
        Converts a PowerShell value to an XML-RPC <value> element string.

    .DESCRIPTION
        Recursively converts strings, booleans, integers, doubles, dates, SecureStrings, hashtables, ordered
        dictionaries, PSCustomObjects and arrays to XML-RPC markup for an XCM request body. Hashtables and
        PSCustomObjects become <struct>, arrays become <array>. SecureStrings are converted to plain text only
        here, at the point the request body is built.

    .PARAMETER InputObject
        The value to convert.

    .EXAMPLE
        ConvertTo-XcmXmlRpcValue -InputObject ([ordered]@{ Username = 'root'; Password = $securePassword })

    .INPUTS
        None.

    .OUTPUTS
        System.String

    .NOTES
        Licensed under the MIT License; see the LICENSE file in the repository root.
        Private function of the XenServer.Conversion.Manager module

    .LINK
        https://docs.xenserver.com/en-us/xenserver/8/conversion-manager
#>
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType([string])]
    param
    (
        [Parameter(Mandatory = $true)]
        [AllowNull()]
        [object]$InputObject
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = 'xcm.convert.to.xml.rpc.value'
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            $invariant = [System.Globalization.CultureInfo]::InvariantCulture
            $convert = {
                param ($value)
                if ($null -eq $value)
                {
                    '<value><string></string></value>'
                }
                elseif ($value -is [System.Security.SecureString])
                {
                    $plainText = [System.Net.NetworkCredential]::new('', $value).Password
                    '<value><string>{0}</string></value>' -f [System.Security.SecurityElement]::Escape($plainText)
                    $plainText = $null
                }
                elseif ($value -is [string])
                {
                    '<value><string>{0}</string></value>' -f [System.Security.SecurityElement]::Escape($value)
                }
                elseif ($value -is [bool])
                {
                    '<value><boolean>{0}</boolean></value>' -f [int]$value
                }
                elseif ($value -is [int] -or $value -is [int16] -or $value -is [byte])
                {
                    '<value><i4>{0}</i4></value>' -f $value
                }
                elseif ($value -is [long])
                {
                    '<value><i8>{0}</i8></value>' -f $value
                }
                elseif ($value -is [double] -or $value -is [single] -or $value -is [decimal])
                {
                    '<value><double>{0}</double></value>' -f ([double]$value).ToString($invariant)
                }
                elseif ($value -is [datetime])
                {
                    '<value><dateTime.iso8601>{0}</dateTime.iso8601></value>' -f $value.ToString('yyyyMMddTHH:mm:ss', $invariant)
                }
                elseif ($value -is [System.Collections.IDictionary])
                {
                    $members = foreach ($key in $value.Keys)
                    {
                        '<member><name>{0}</name>{1}</member>' -f [System.Security.SecurityElement]::Escape([string]$key), (& $convert $value[$key])
                    }
                    '<value><struct>{0}</struct></value>' -f ($members -join '')
                }
                elseif ($value -is [System.Management.Automation.PSCustomObject])
                {
                    $members = foreach ($property in $value.PSObject.Properties)
                    {
                        '<member><name>{0}</name>{1}</member>' -f [System.Security.SecurityElement]::Escape($property.Name), (& $convert $property.Value)
                    }
                    '<value><struct>{0}</struct></value>' -f ($members -join '')
                }
                elseif ($value -is [System.Collections.IEnumerable])
                {
                    $items = foreach ($item in $value)
                    {
                        & $convert $item
                    }
                    '<value><array><data>{0}</data></array></value>' -f ($items -join '')
                }
                else
                {
                    $errorRecord = [System.Management.Automation.ErrorRecord]::new(
                        [System.NotSupportedException]::new(('XML-RPC conversion does not support values of type {0}.' -f $value.GetType().FullName)),
                        'UnsupportedXmlRpcType',
                        [System.Management.Automation.ErrorCategory]::InvalidType,
                        $value
                    )
                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }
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
            $PSCmdlet.WriteObject((& $convert $InputObject))
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Converted value to XML-RPC.")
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
