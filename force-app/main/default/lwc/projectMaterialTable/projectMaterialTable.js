import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ProjectMaterialTable extends LightningElement {
    // ===== INPUT PROPERTIES FROM FLOW =====
    // Boolean properties must NOT be initialized to true (LWC rule)
    @api waiverId; // Required: The Waiver record ID
    @api existingRecords = []; // Optional: Existing records collection
    @api showInstructions; // Boolean: defaults handled via getter
    @api showSummary; // Boolean: defaults handled via getter  
    @api maxRows = 200; // Number: Maximum rows allowed
    
    // ===== INTERNAL PROPERTIES =====
    @track projectMaterials = [];
    @track draftValues = [];
    _deletedRecordIds = [];
    
    // Private properties for boolean defaults
    _showInstructions;
    _showSummary;
    
    // Handle default values for boolean properties
    get displayInstructions() {
        return this.showInstructions !== undefined ? this.showInstructions : true;
    }
    
    get displaySummary() {
        return this.showSummary !== undefined ? this.showSummary : true;
    }
    
    // ===== TABLE CONFIGURATION =====
    columns = [
        { label: 'Level', fieldName: 'Level__c', type: 'text', editable: true, 
          cellAttributes: { class: { fieldName: 'levelClass' }},
          typeAttributes: { required: true }},
        { label: 'Material Ref #', fieldName: 'Name', type: 'text', editable: false,
          cellAttributes: { class: 'slds-text-color_weak' }},
        { label: 'Components/Subcomponents', fieldName: 'Project_Components_Subcomponents__c', 
          type: 'text', editable: true, wrapText: true,
          typeAttributes: { required: true }},
        { label: 'Qty', fieldName: 'Quantity_QTY__c', type: 'number', editable: true,
          typeAttributes: { required: true, minimumFractionDigits: 0, maximumFractionDigits: 2 }},
        { label: 'Unit of Measure', fieldName: 'Unit_of_Measure__c', type: 'text', editable: true,
          typeAttributes: { required: true }},
        { label: 'Non-U.S. Cost/Unit', fieldName: 'Non_U_S_Material_Cost_Unit_of_Measure__c', 
          type: 'currency', editable: true, 
          cellAttributes: { alignment: 'left' }},
        { label: 'Total Non-U.S. Cost', fieldName: 'Total_Non_U_S_Material_Cost__c', 
          type: 'currency', editable: false,
          cellAttributes: { alignment: 'left', class: 'slds-text-color_weak' }},
        { label: 'Country of Non-U.S.', fieldName: 'Country_of_Non_U_S_Materials__c', 
          type: 'text', editable: true,
          typeAttributes: { maxLength: 2 }},
        { label: 'U.S. Cost/Unit', fieldName: 'U_S_Material_Cost_per_Unit_of_Measure__c', 
          type: 'currency', editable: true, 
          cellAttributes: { alignment: 'left' }},
        { label: 'Total U.S. Cost', fieldName: 'Total_U_S_Material_Cost__c', 
          type: 'currency', editable: false,
          cellAttributes: { alignment: 'left', class: 'slds-text-color_weak' }},
        { label: 'Total Material Cost', fieldName: 'Total_Material_Cost__c', 
          type: 'currency', editable: false,
          cellAttributes: { alignment: 'left', class: 'slds-text-color_weak' }},
        { type: 'action', typeAttributes: { rowActions: this.getRowActions }}
    ];

    getRowActions = [
        { label: 'Delete', name: 'delete' },
        { label: 'Duplicate', name: 'duplicate' }
    ];

    // ===== LIFECYCLE METHODS =====
    connectedCallback() {
        this.initializeTable();
    }

    initializeTable() {
        // Initialize with existing records or empty array
        if (this.existingRecords && this.existingRecords.length > 0) {
            this.projectMaterials = this.processExistingRecords(this.existingRecords);
        } else {
            this.projectMaterials = [];
            // Add a blank row for new entry if starting fresh
            this.addNewRow();
        }
    }

    processExistingRecords(records) {
        return records.map(record => ({
            ...record,
            tempId: record.Id || 'temp_' + Date.now() + '_' + Math.random(),
            isExisting: !!record.Id,
            isModified: false,
            // Ensure calculated fields are numbers
            Total_Non_U_S_Material_Cost__c: this.calculateNonUSTotal(record),
            Total_U_S_Material_Cost__c: this.calculateUSTotal(record),
            Total_Material_Cost__c: this.calculateTotal(record),
            // Add CSS class based on level
            levelClass: this.getLevelClass(record.Level__c)
        }));
    }

    // ===== HELPER METHODS =====
    getLevelClass(level) {
        switch(level) {
            case '0': return 'slds-theme_shade';
            case '1': return 'slds-theme_alt-inverse';
            default: return '';
        }
    }

    addNewRow() {
        // Check max rows limit
        if (this.projectMaterials.length >= this.maxRows) {
            this.showToast('Warning', `Maximum of ${this.maxRows} rows allowed`, 'warning');
            return;
        }

        const newRecord = {
            tempId: 'temp_' + Date.now() + '_' + Math.random(),
            Waiver__c: this.waiverId,
            Level__c: '',
            Name: 'Auto-Number', // Display placeholder for auto-number
            Project_Components_Subcomponents__c: '',
            Quantity_QTY__c: null,
            Unit_of_Measure__c: '',
            Non_U_S_Material_Cost_Unit_of_Measure__c: 0,
            Total_Non_U_S_Material_Cost__c: 0,
            Country_of_Non_U_S_Materials__c: '',
            U_S_Material_Cost_per_Unit_of_Measure__c: 0,
            Total_U_S_Material_Cost__c: 0,
            Total_Material_Cost__c: 0,
            isNew: true,
            isExisting: false,
            isModified: false,
            levelClass: ''
        };
        
        this.projectMaterials = [...this.projectMaterials, newRecord];
    }

    // ===== EVENT HANDLERS =====
    handleAddRow() {
        this.addNewRow();
        this.showToast('Info', 'New row added. Fill in the details.', 'info');
    }

    handleCellChange(event) {
        const draftValues = event.detail.draftValues;
        
        draftValues.forEach(draft => {
            const index = this.projectMaterials.findIndex(
                record => (record.Id === draft.Id) || (record.tempId === draft.tempId)
            );
            
            if (index !== -1) {
                // Update the record with draft values
                this.projectMaterials[index] = {
                    ...this.projectMaterials[index],
                    ...draft,
                    isModified: true
                };
                
                // Update level class if level changed
                if (draft.Level__c !== undefined) {
                    this.projectMaterials[index].levelClass = this.getLevelClass(draft.Level__c);
                }
                
                // Recalculate totals
                this.calculateTotals(index);
            }
        });
        
        // Clear draft values after processing
        this.draftValues = [];
        
        // Force re-render
        this.projectMaterials = [...this.projectMaterials];
    }

    handleRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;
        
        switch(actionName) {
            case 'delete':
                this.deleteRow(row);
                break;
            case 'duplicate':
                this.duplicateRow(row);
                break;
            case 'clear':
                this.clearRow(row);
                break;
        }
    }

    handleSave() {
        // Validate required fields
        const validation = this.validateRecords();
        
        if (!validation.isValid) {
            this.showToast('Error', validation.message, 'error');
            return;
        }
        
        // Filter out empty rows
        const validRecords = this.projectMaterials.filter(record => 
            record.Project_Components_Subcomponents__c || 
            record.Quantity_QTY__c || 
            (record.Id && record.isExisting)
        );
        
        if (validRecords.length === 0) {
            this.showToast('Warning', 'No records to save', 'warning');
            return;
        }
        
        // Fire save event for parent component or Flow
        const saveEvent = new CustomEvent('save', {
            detail: {
                records: validRecords,
                deletedIds: this._deletedRecordIds
            }
        });
        this.dispatchEvent(saveEvent);
        
        this.showToast('Success', `${validRecords.length} record(s) ready for save`, 'success');
    }

    // ===== CALCULATION METHODS =====
    calculateTotals(index) {
        const record = this.projectMaterials[index];
        
        // Calculate individual totals
        record.Total_Non_U_S_Material_Cost__c = this.calculateNonUSTotal(record);
        record.Total_U_S_Material_Cost__c = this.calculateUSTotal(record);
        record.Total_Material_Cost__c = this.calculateTotal(record);
    }

    calculateNonUSTotal(record) {
        const qty = parseFloat(record.Quantity_QTY__c) || 0;
        const nonUSCost = parseFloat(record.Non_U_S_Material_Cost_Unit_of_Measure__c) || 0;
        return qty * nonUSCost;
    }

    calculateUSTotal(record) {
        const qty = parseFloat(record.Quantity_QTY__c) || 0;
        const usCost = parseFloat(record.U_S_Material_Cost_per_Unit_of_Measure__c) || 0;
        return qty * usCost;
    }

    calculateTotal(record) {
        return this.calculateNonUSTotal(record) + this.calculateUSTotal(record);
    }

    // ===== ROW ACTIONS =====
    deleteRow(row) {
        const index = this.projectMaterials.findIndex(
            record => (record.Id === row.Id) || (record.tempId === row.tempId)
        );
        
        if (index !== -1) {
            // If deleting an existing record, track it for deletion
            if (row.Id && row.isExisting) {
                this._deletedRecordIds.push(row.Id);
            }
            
            this.projectMaterials.splice(index, 1);
            this.projectMaterials = [...this.projectMaterials];
            
            this.showToast('Info', 'Row removed.', 'info');
        }
    }

    duplicateRow(row) {
        // Check max rows limit
        if (this.projectMaterials.length >= this.maxRows) {
            this.showToast('Warning', `Maximum of ${this.maxRows} rows allowed`, 'warning');
            return;
        }

        const newRecord = {
            ...row,
            tempId: 'temp_' + Date.now() + '_' + Math.random(),
            Id: null,
            Name: 'Auto-Number',
            isNew: true,
            isExisting: false,
            isModified: false
        };
        
        this.projectMaterials = [...this.projectMaterials, newRecord];
        this.showToast('Success', 'Row duplicated', 'success');
    }

    clearRow(row) {
        const index = this.projectMaterials.findIndex(
            record => (record.Id === row.Id) || (record.tempId === row.tempId)
        );
        
        if (index !== -1) {
            // Clear all editable fields but keep the row
            this.projectMaterials[index] = {
                ...this.projectMaterials[index],
                Level__c: '',
                Project_Components_Subcomponents__c: '',
                Quantity_QTY__c: null,
                Unit_of_Measure__c: '',
                Non_U_S_Material_Cost_Unit_of_Measure__c: 0,
                U_S_Material_Cost_per_Unit_of_Measure__c: 0,
                Country_of_Non_U_S_Materials__c: '',
                Total_Non_U_S_Material_Cost__c: 0,
                Total_U_S_Material_Cost__c: 0,
                Total_Material_Cost__c: 0,
                isModified: true,
                levelClass: ''
            };
            
            this.projectMaterials = [...this.projectMaterials];
            this.showToast('Info', 'Row cleared', 'info');
        }
    }

    // ===== VALIDATION =====
    validateRecords() {
        let isValid = true;
        let message = '';
        let invalidRows = [];
        
        this.projectMaterials.forEach((record, index) => {
            // Skip validation for empty new rows
            if (record.isNew && !record.Project_Components_Subcomponents__c && 
                !record.Quantity_QTY__c) {
                return;
            }
            
            // Validate required fields for non-empty rows
            if (record.Project_Components_Subcomponents__c || record.Quantity_QTY__c) {
                if (!record.Level__c || !record.Project_Components_Subcomponents__c || 
                    !record.Quantity_QTY__c || !record.Unit_of_Measure__c) {
                    isValid = false;
                    invalidRows.push(index + 1);
                }
            }
            
            // Validate country code length
            if (record.Country_of_Non_U_S_Materials__c && 
                record.Country_of_Non_U_S_Materials__c.length > 2) {
                isValid = false;
                message = 'Country code must be 2 characters or less (ISO format)';
            }
            
            // Validate Level values
            if (record.Level__c && !['0', '1', '2'].includes(record.Level__c)) {
                isValid = false;
                message = 'Level must be 0, 1, or 2';
            }
        });
        
        if (!message && invalidRows.length > 0) {
            message = `Please fill in all required fields for row(s): ${invalidRows.join(', ')}`;
        }
        
        return { isValid, message };
    }

    // ===== UTILITY METHODS =====
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }

    // ===== OUTPUT PROPERTIES FOR FLOW =====
    @api
    get outputRecords() {
        return this.projectMaterials.filter(record => 
            record.Project_Components_Subcomponents__c || 
            record.Quantity_QTY__c ||
            (record.Id && record.isExisting)
        ).map(record => {
            const cleanRecord = { ...record };
            // Remove internal tracking fields
            delete cleanRecord.tempId;
            delete cleanRecord.isNew;
            delete cleanRecord.isExisting;
            delete cleanRecord.isModified;
            delete cleanRecord.levelClass;
            // Remove Name field for new records (auto-number will be generated)
            if (!cleanRecord.Id) {
                delete cleanRecord.Name;
            }
            return cleanRecord;
        });
    }

    @api
    get recordsToCreate() {
        return this.outputRecords.filter(record => !record.Id);
    }

    @api
    get recordsToUpdate() {
        return this.outputRecords.filter(record => 
            record.Id && this.projectMaterials.some(pm => 
                pm.Id === record.Id && pm.isModified
            )
        );
    }

    @api
    get deletedRecordIds() {
        return this._deletedRecordIds;
    }

    @api
    get totalUSCost() {
        return this.projectMaterials.reduce((sum, record) => 
            sum + (parseFloat(record.Total_U_S_Material_Cost__c) || 0), 0
        );
    }

    @api
    get totalNonUSCost() {
        return this.projectMaterials.reduce((sum, record) => 
            sum + (parseFloat(record.Total_Non_U_S_Material_Cost__c) || 0), 0
        );
    }

    @api
    get totalMaterialCost() {
        return this.projectMaterials.reduce((sum, record) => 
            sum + (parseFloat(record.Total_Material_Cost__c) || 0), 0
        );
    }
    
    @api
    get usPercentage() {
        const total = this.totalMaterialCost;
        return total > 0 ? (this.totalUSCost / total) * 100 : 0;
    }
    
    @api
    get nonUSPercentage() {
        const total = this.totalMaterialCost;
        return total > 0 ? (this.totalNonUSCost / total) * 100 : 0;
    }

    @api
    get hasValidRecords() {
        return this.outputRecords.length > 0;
    }

    @api
    get recordCount() {
        return this.projectMaterials.filter(record => 
            record.Project_Components_Subcomponents__c || record.Quantity_QTY__c
        ).length;
    }

    // ===== PUBLIC METHODS (callable from Flow) =====
    @api
    refresh() {
        this.initializeTable();
    }

    @api
    validate() {
        const validation = this.validateRecords();
        if (!validation.isValid) {
            this.showToast('Validation Error', validation.message, 'error');
        }
        return validation.isValid;
    }
}