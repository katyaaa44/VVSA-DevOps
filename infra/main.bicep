// Želaný stav celého prostredia: resource group, App Service plán F1 a webová aplikácia.
// Tento súbor je jediný zdroj pravdy o infraštruktúre. Zmeny robte iba cez pull request.
//
// Náhľad zmeny:  az deployment sub what-if --location swedencentral --parameters infra/main.dev.bicepparam
// Nasadenie:     az deployment sub create  --location swedencentral --parameters infra/main.dev.bicepparam
targetScope = 'subscription'

@description('Azure región pre všetky zdroje. Musí byť povolený pre vašu subscription.')
param location string = 'swedencentral'

@description('Názov resource group.')
@minLength(1)
@maxLength(90)
param resourceGroupName string

@description('Názov webovej aplikácie. Musí byť globálne jedinečný: tvorí adresu <názov>.azurewebsites.net.')
@minLength(2)
@maxLength(60)
param webAppName string

@description('Názov App Service plánu.')
param appServicePlanName string = 'plan-${webAppName}'

@description('Runtime aplikácie vo formáte linuxFxVersion. Musí sedieť s verziou .NET v aplikácii.')
param linuxFxVersion string = 'DOTNETCORE|10.0'

@description('Značky (tags) pre všetky zdroje.')
param tags object = {
  course: 'fmfi-devops'
  managedBy: 'bicep'
}

resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

module app 'modules/app.bicep' = {
  name: 'app'
  scope: rg
  params: {
    location: location
    webAppName: webAppName
    appServicePlanName: appServicePlanName
    linuxFxVersion: linuxFxVersion
    tags: tags
  }
}

output resourceGroupName string = rg.name
output webAppName string = app.outputs.webAppName
output webAppUrl string = app.outputs.webAppUrl
