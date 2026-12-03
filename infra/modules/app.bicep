// App Service plán Free F1 (Linux) a webová aplikácia.
// Plán je zámerne pevne F1, aby nikto omylom nevytvoril platený plán.

@description('Azure región.')
param location string

@description('Názov webovej aplikácie.')
param webAppName string

@description('Názov App Service plánu.')
param appServicePlanName string

@description('Runtime aplikácie vo formáte linuxFxVersion, napríklad DOTNETCORE|10.0.')
param linuxFxVersion string

@description('Značky (tags) pre zdroje.')
param tags object

resource plan 'Microsoft.Web/serverfarms@2024-04-01' = {
  name: appServicePlanName
  location: location
  tags: tags
  kind: 'linux'
  sku: {
    name: 'F1'
    tier: 'Free'
  }
  properties: {
    reserved: true // true = Linux plán
  }
}

resource site 'Microsoft.Web/sites@2024-04-01' = {
  name: webAppName
  location: location
  tags: tags
  kind: 'app,linux'
  properties: {
    serverFarmId: plan.id
    httpsOnly: true
  }
}

// Nastavenia aplikácie sú v samostatnom zdroji sites/config 'web', nie v site.properties.siteConfig.
// Azure pri čítaní webovej aplikácie siteConfig nevracia. what-if by potom hlásil zmenu pri každom behu
// a kontrola driftu by zlyhala aj bez ručnej zmeny. Zdroj config 'web' Azure vracia, takže what-if porovná skutočné hodnoty.
resource webConfig 'Microsoft.Web/sites/config@2024-04-01' = {
  parent: site
  name: 'web'
  properties: {
    linuxFxVersion: linuxFxVersion
    alwaysOn: false // F1 nepodporuje Always On
    ftpsState: 'Disabled'
    minTlsVersion: '1.2'
  }
}

output webAppName string = site.name
output webAppUrl string = 'https://${site.properties.defaultHostName}'
