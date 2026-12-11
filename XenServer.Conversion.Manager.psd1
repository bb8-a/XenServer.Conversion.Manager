@{
    # Script module file associated with this manifest
    RootModule = 'XenServer.Conversion.Manager.psm1'

    # Version number of this module
    ModuleVersion = '1.0.0.0'

    # Supported PSEditions (Windows PowerShell 5.1 = Desktop, PowerShell 7 = Core)
    CompatiblePSEditions = @('Desktop', 'Core')

    # ID used to uniquely identify this module
    GUID = '24fe807f-cd13-4ece-8945-0fafeb05b054'

    # Author of this module
    Author = 'Oort Cloud Systems'

    # Company or vendor of this module
    CompanyName = 'Oort Cloud Systems'

    # Copyright statement for this module
    Copyright = '(c) 2024-2026 Oort Cloud Systems. All rights reserved. Licensed under the MIT License.'

    # Description of the functionality provided by this module
    Description = 'Cmdlets for the XenServer Conversion Manager (XCM) virtual appliance XML-RPC API: connect to an appliance, list conversion jobs and their progress, create or replay conversion jobs, wait for jobs to finish and clear job records. Not affiliated with or endorsed by Cloud Software Group or Citrix.'

    # Minimum version of the PowerShell engine required by this module
    PowerShellVersion = '5.1'

    # Functions to export from this module. Keep this list in step with the files in the public folder.
    FunctionsToExport = @(
        'Clear-XcmJob'
        'Connect-XcmServer'
        'Disconnect-XcmServer'
        'Get-XcmJob'
        'New-XcmJob'
        'Wait-XcmJob'
    )

    # Cmdlets, variables and aliases are not exported. Use explicit empty arrays rather than wildcards.
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()

    # Private data to pass to the module specified in RootModule
    PrivateData = @{
        PSData = @{
            # Tags applied to this module. These help with module discovery in online galleries.
            Tags = @('XenServer', 'XCM', 'ConversionManager', 'VMware', 'Migration', 'XML-RPC', 'API', 'Windows', 'Linux', 'macOS', 'PSEdition_Desktop', 'PSEdition_Core')

            # A URL to the license for this module
            LicenseUri = 'https://github.com/bb8-a/XenServer.Conversion.Manager/blob/main/LICENSE'

            # A URL to the main website for this project
            ProjectUri = 'https://github.com/bb8-a/XenServer.Conversion.Manager'

            # Release notes for this module
            ReleaseNotes = 'Initial release. 6 cmdlets for connecting to an XCM appliance and listing, creating, replaying, waiting for and clearing conversion jobs.'
        }
    }

    # HelpInfo URI of this module
    # HelpInfoURI = ''
}
