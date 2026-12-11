function ConvertFrom-XcmXmlRpcValue
{
<#
    .SYNOPSIS
        Converts an XML-RPC <value> element to a PowerShell value.

    .DESCRIPTION
        Recursively converts an XML-RPC <value> node from an XCM response. <struct> becomes a PSCustomObject
        (member order kept), <array> becomes an object array, and scalar types become their .NET types. Any
        struct member named Password that holds a string is returned as a read-only SecureString.

    .PARAMETER Node
        The XML-RPC <value> element to convert.

    .EXAMPLE
        ConvertFrom-XcmXmlRpcValue -Node $xml.SelectSingleNode('/methodResponse/params/param/value')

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
        [ValidateNotNull()]
        [System.Xml.XmlElement]$Node
    )
    begin
    {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $cmdName = $PSCmdlet.MyInvocation.MyCommand.Name
        $operationId = 'xcm.convert.from.xml.rpc.value'
        $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Information,Start $cmdName (ParameterSet: $($PSCmdlet.ParameterSetName)).")
        try
        {
            $invariant = [System.Globalization.CultureInfo]::InvariantCulture
            $convert = {
                param ($valueNode)
                $typeNode = $valueNode.SelectSingleNode('*')
                if ($null -eq $typeNode)
                {
                    $valueNode.InnerText
                }
                else
                {
                    switch ($typeNode.LocalName)
                    {
                        'string'
                        {
                            $typeNode.InnerText
                        }
                        { $_ -in @('i4', 'int') }
                        {
                            [int]::Parse($typeNode.InnerText.Trim(), $invariant)
                        }
                        'i8'
                        {
                            [long]::Parse($typeNode.InnerText.Trim(), $invariant)
                        }
                        'boolean'
                        {
                            $typeNode.InnerText.Trim() -in @('1', 'true')
                        }
                        'double'
                        {
                            [double]::Parse($typeNode.InnerText.Trim(), $invariant)
                        }
                        'dateTime.iso8601'
                        {
                            $parsedDate = [datetime]::MinValue
                            if ([datetime]::TryParseExact($typeNode.InnerText.Trim(), 'yyyyMMddTHH:mm:ss', $invariant, [System.Globalization.DateTimeStyles]::None, [ref]$parsedDate))
                            {
                                $parsedDate
                            }
                            else
                            {
                                $typeNode.InnerText
                            }
                        }
                        'base64'
                        {
                            , [System.Convert]::FromBase64String($typeNode.InnerText.Trim())
                        }
                        'nil'
                        {
                            $null
                        }
                        'array'
                        {
                            $items = foreach ($itemNode in $typeNode.SelectNodes('data/value'))
                            {
                                & $convert $itemNode
                            }
                            , @($items)
                        }
                        'struct'
                        {
                            $properties = [ordered]@{}
                            foreach ($memberNode in $typeNode.SelectNodes('member'))
                            {
                                $memberName = $memberNode.SelectSingleNode('name').InnerText
                                $memberValue = & $convert $memberNode.SelectSingleNode('value')
                                $properties[$memberName] = if ($memberName -eq 'Password' -and $memberValue -is [string])
                                {
                                    $securePassword = [System.Security.SecureString]::new()
                                    foreach ($character in $memberValue.ToCharArray())
                                    {
                                        $securePassword.AppendChar($character)
                                    }
                                    $securePassword.MakeReadOnly()
                                    $securePassword
                                }
                                else
                                {
                                    $memberValue
                                }
                            }
                            [pscustomobject]$properties
                        }
                        default
                        {
                            $typeNode.InnerText
                        }
                    }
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
            $PSCmdlet.WriteObject((& $convert $Node))
            $PSCmdlet.WriteVerbose("$([DateTime]::Now.ToString('yyyy-MM-dd hh:mm:ss tt zzz')),$operationId,Success,Converted XML-RPC value.")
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
