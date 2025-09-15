# LWC Component Reference - Actual Properties
## Based on Deployed projectMaterialTable Component

**IMPORTANT:** This is a reference file showing the actual component properties. Your original Project Guide.ini is correct about `recordId` - that's the standard Flow system variable.

---

## Component Name
- **Actual Component Name:** `projectMaterialTable`
- **Display Label:** "Project Material Table"

## INPUT Properties (Flow → Component)

### Required Input
```
Property Name: waiverId
Flow Variable: recordId (✅ Your guide is CORRECT - use recordId from Flow)
Type: String
Description: Pass {!recordId} from Flow to component's waiverId property
```

### Optional Inputs
```
Property Name: existingRecords
Flow Variable: colExistingMaterials (from your guide)
Type: Project_Material__c[]
Description: Collection from Get Records element

Property Name: showInstructions
Type: Boolean
Default: true

Property Name: showSummary
Type: Boolean
Default: true

Property Name: maxRows
Type: Integer
Default: 200
```

## OUTPUT Properties (Component → Flow)

### Record Collections
```
Component Property: outputRecords
Store in Flow Variable: colOutputMaterials (from your guide)
Type: Project_Material__c[]
Description: All materials from component

Component Property: recordsToCreate
Store in Flow Variable: colNewMaterials (from your guide)
Type: Project_Material__c[]
Description: New records to create

Component Property: recordsToUpdate
Store in Flow Variable: colUpdatedMaterials (from your guide)
Type: Project_Material__c[]
Description: Modified existing records

Component Property: deletedRecordIds
Store in Flow Variable: colDeletedIds (from your guide)
Type: String[]
Description: IDs of deleted records
```

### Calculated Values (Component outputs as String)
```
Component Property: totalUSCost
Store in Flow Variable: varTotalUSCost
Flow Variable Type: Text (not Number!)
Description: Component returns string value

Component Property: totalNonUSCost
Store in Flow Variable: varTotalNonUSCost
Flow Variable Type: Text (not Number!)
Description: Component returns string value

Component Property: totalMaterialCost
Store in Flow Variable: varTotalMaterialCost
Flow Variable Type: Text (not Number!)
Description: Component returns string value

Component Property: usPercentage
Store in Flow Variable: varUSPercentage
Flow Variable Type: Text (not Number!)
Description: Component returns string value

Component Property: nonUSPercentage
Store in Flow Variable: varNonUSPercentage
Flow Variable Type: Text (not Number!)
Description: Component returns string value
```

### Additional Outputs
```
Component Property: hasValidRecords
Store in Flow Variable: varHasValidRecords (from your guide)
Type: Boolean
Description: True if records exist to save

Component Property: recordCount
Store in Flow Variable: varRecordCount (new)
Type: Integer
Description: Number of material records
```

---

## Key Corrections from Original Analysis

1. **recordId is CORRECT** - Your guide properly uses Flow's system recordId variable
2. **Variable names in your guide are fine** - Just need to map them to correct component properties
3. **Main issue:** Component outputs calculated values as Text/String, not Number
4. **Mapping:** Flow variables → Component properties have different names

## Corrected Component Configuration

### Input Properties Mapping:
- **Waiver Record ID**: `{!recordId}` (Flow) → `waiverId` (Component)
- **Existing Materials**: `{!colExistingMaterials}` (Flow) → `existingRecords` (Component)

### Output Properties Mapping:
- **outputRecords** (Component) → `{!colOutputMaterials}` (Flow Variable)
- **recordsToCreate** (Component) → `{!colNewMaterials}` (Flow Variable)
- **recordsToUpdate** (Component) → `{!colUpdatedMaterials}` (Flow Variable)
- **deletedRecordIds** (Component) → `{!colDeletedIds}` (Flow Variable)
- **totalUSCost** (Component) → `{!varTotalUSCost}` (Flow Variable - but change to Text type)

## Summary
Your Project Guide.ini structure and Flow variables are mostly correct. The main changes needed:
1. Change calculated value variables from Number to Text type
2. Understand the property name mapping between Flow and Component
3. Keep using `recordId` in Flow (you were right!)