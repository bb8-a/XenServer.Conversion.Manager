<#
    Module Name: XenServer.Conversion.Manager
    Description: PowerShell functions for the XenServer Conversion Manager (XCM) virtual appliance XML-RPC API. They connect to an XCM appliance, list conversion jobs and their progress, create (replay) conversion jobs, wait for jobs to finish and clear job records, so you can run VMware-to-XenServer conversions without the XenCenter wizard.
    Security and privacy notes:
    - The XenServer credential passed to Connect-XcmServer is kept in module scope as a PSCredential for the session only, and is never written to disk.
    - XCM's XML-RPC API takes passwords as plain text inside the HTTPS request body. They are converted from SecureString only when the request body is built.
    - Password members in XCM responses (for example JobInfo.Source.Password) are returned as SecureString.
    - Request and response bodies are never written to the verbose stream, because they contain passwords.
    - -SkipCertificateCheck turns off TLS certificate validation for XCM requests only, and only while a request runs. Use it only for appliances with a self-signed certificate on a trusted network.
#>

# Session state set by Connect-XcmServer
$script:XcmSession = $null

# TLS 1.2 for Windows PowerShell 5.1
if ($PSVersionTable.PSEdition -ne 'Core')
{
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor [System.Net.SecurityProtocolType]::Tls12
}

# Certificate validation callback for -SkipCertificateCheck on Windows PowerShell 5.1
if ($PSVersionTable.PSEdition -ne 'Core' -and -not ('XenServer.Conversion.Manager.CertificateBypass' -as [type]))
{
    Add-Type -TypeDefinition @'
namespace XenServer.Conversion.Manager
{
    public static class CertificateBypass
    {
        public static readonly System.Net.Security.RemoteCertificateValidationCallback Callback = AcceptAll;

        private static bool AcceptAll(object sender, System.Security.Cryptography.X509Certificates.X509Certificate certificate, System.Security.Cryptography.X509Certificates.X509Chain chain, System.Net.Security.SslPolicyErrors sslPolicyErrors)
        {
            return true;
        }
    }
}
'@
}

# Load private (priv_Verb-Noun.ps1) and public (func_Verb-Noun.ps1) functions
foreach ($folder in @('private', 'public'))
{
    $folderPath = Join-Path -Path $PSScriptRoot -ChildPath $folder
    if (Test-Path -Path $folderPath)
    {
        foreach ($file in (Get-ChildItem -Path $folderPath -Filter '*.ps1' -File))
        {
            . $file.FullName
        }
    }
}

# Export public functions only
Export-ModuleMember -Function @(
    'Connect-XcmServer',
    'Disconnect-XcmServer',
    'Get-XcmJob',
    'New-XcmJob',
    'Clear-XcmJob',
    'Wait-XcmJob'
)
