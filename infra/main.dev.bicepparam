using 'main.bicep'

// Prostredie dev. Zmeňte hodnoty na vlastné a zmenu commitnite.
// webAppName musí byť globálne jedinečný (iba malé písmená, číslice a pomlčky).
param resourceGroupName = 'rg-vvsa-devops-biriukova-dovhosheia'
param webAppName = 'fmfi-devops-biriukova-dovhosheia-2026'
param location = 'swedencentral'

param tags = {
  course: 'fmfi-devops'
  managedBy: 'bicep'
  environment: 'dev'
}
