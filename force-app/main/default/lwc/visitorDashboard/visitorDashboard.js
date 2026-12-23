
import { LightningElement, wire } from 'lwc';

import getVisitors from '@salesforce/apex/VisitorController.getVisitors';
import updateVisitor from '@salesforce/apex/VisitorController.updateVisitor';
import deleteVisitor from '@salesforce/apex/VisitorController.deleteVisitor';
import checkInVisitor from '@salesforce/apex/VisitorController.checkInVisitor';
import checkOutVisitor from '@salesforce/apex/VisitorController.checkOutVisitor';

import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class VisitorDashboard extends LightningElement {

    visitors = [];
    allVisitors = [];
    wiredVisitorsResult;
    errorMessage = '';

    isLoading = false;
    isSaving = false;

    searchKey = '';
    selectedStatus = 'All';

    showEditForm = false;
    selectedVisitorId = null;

    editVisitorName = '';
    editPhone = '';
    editEmail = '';
    editPurpose = '';
    editPersonToVisit = '';

    showDetails = false;
    selectedVisitorDetails = {};

    statusOptions = [
        { label: 'All Visitors', value: 'All' },
        { label: 'Registered', value: 'Registered' },
        { label: 'Checked In', value: 'Checked In' },
        { label: 'Checked Out', value: 'Checked Out' }
    ];

    purposeOptions = [
        { label: 'Meeting', value: 'Meeting' },
        { label: 'Interview', value: 'Interview' },
        { label: 'Business', value: 'Business' },
        { label: 'Personal', value: 'Personal' },
        { label: 'Other', value: 'Other' }
    ];

    get totalVisitors() {
        return this.allVisitors.length;
    }

    get registeredCount() {
        return this.allVisitors.filter(
            visitor => visitor.Status__c === 'Registered'
        ).length;
    }

    get checkedInCount() {
        return this.allVisitors.filter(
            visitor => visitor.Status__c === 'Checked In'
        ).length;
    }

    get checkedOutCount() {
        return this.allVisitors.filter(
            visitor => visitor.Status__c === 'Checked Out'
        ).length;
    }

    get hasVisitors() {
        return this.visitors.length > 0;
    }

    get hasNoVisitors() {
        return !this.isLoading && this.visitors.length === 0;
    }

    @wire(getVisitors)
    wiredVisitors(result) {
        this.wiredVisitorsResult = result;

        if (result.data) {
            this.allVisitors = result.data.map(visitor => ({
                ...visitor,
                showCheckIn: visitor.Status__c === 'Registered',
                showCheckOut: visitor.Status__c === 'Checked In',

                statusClass:
                    visitor.Status__c === 'Registered'
                        ? 'status-registered'
                        : visitor.Status__c === 'Checked In'
                            ? 'status-checked-in'
                            : 'status-checked-out'
            }));

            this.filterVisitors();
            this.errorMessage = '';

        } else if (result.error) {
            this.visitors = [];
            this.allVisitors = [];

            this.errorMessage =
                result.error.body?.message ||
                result.error.message ||
                'Unable to load visitor records.';
        }
    }

    handleEdit(event) {
        const visitorId = event.currentTarget.dataset.id;

        const visitor = this.allVisitors.find(
            item => item.Id === visitorId
        );

        if (!visitor) {
            this.showToast('Error', 'Visitor not found.', 'error');
            return;
        }

        this.selectedVisitorId = visitor.Id;
        this.editVisitorName = visitor.Name || '';
        this.editPhone = visitor.Phone_Number__c || '';
        this.editEmail = visitor.Email__c || '';
        this.editPurpose = visitor.Purpose__c || '';
        this.editPersonToVisit = visitor.Person_to_Visit__c || '';

        this.showEditForm = true;
    }

    handleEditChange(event) {
        const field = event.target.dataset.field;
        const value = event.target.value;

        if (field === 'visitorName') {
            this.editVisitorName = value;
        } else if (field === 'phone') {
            this.editPhone = value;
        } else if (field === 'email') {
            this.editEmail = value;
        } else if (field === 'purpose') {
            this.editPurpose = value;
        } else if (field === 'personToVisit') {
            this.editPersonToVisit = value;
        }
    }

    async handleSaveEdit() {
        const inputs = [
            ...this.template.querySelectorAll(
                'lightning-input, lightning-combobox'
            )
        ];

        let isValid = true;

        inputs.forEach(input => {
            if (!input.reportValidity()) {
                isValid = false;
            }
        });

        if (!isValid) {
            this.showToast(
                'Validation Error',
                'Please correct the highlighted fields.',
                'error'
            );
            return;
        }

        if (!this.editVisitorName.trim()) {
            this.showToast(
                'Validation Error',
                'Visitor name is required.',
                'error'
            );
            return;
        }

        this.isSaving = true;

        try {
            await updateVisitor({
                visitorId: this.selectedVisitorId,
                visitorName: this.editVisitorName.trim(),
                phone: this.editPhone,
                email: this.editEmail,
                purpose: this.editPurpose,
                personToVisit: this.editPersonToVisit
            });

            await refreshApex(this.wiredVisitorsResult);

            this.showToast(
                'Success',
                'Visitor details updated successfully!',
                'success'
            );

            this.handleCancelEdit();

        } catch (error) {
            this.showToast(
                'Error',
                error.body?.message || 'Unable to update visitor.',
                'error'
            );
        } finally {
            this.isSaving = false;
        }
    }

    handleCancelEdit() {
        this.showEditForm = false;
        this.selectedVisitorId = null;

        this.editVisitorName = '';
        this.editPhone = '';
        this.editEmail = '';
        this.editPurpose = '';
        this.editPersonToVisit = '';
    }

    handleSearch(event) {
        this.searchKey = event.target.value.toLowerCase().trim();
        this.filterVisitors();
    }

    handleStatusChange(event) {
        this.selectedStatus = event.detail.value;
        this.filterVisitors();
    }

    filterVisitors() {
        this.visitors = this.allVisitors.filter(visitor => {
            const searchText = [
                visitor.Name,
                visitor.Phone_Number__c,
                visitor.Email__c,
                visitor.Purpose__c,
                visitor.Person_to_Visit__c
            ].join(' ').toLowerCase();

            const matchesSearch =
                !this.searchKey || searchText.includes(this.searchKey);

            const matchesStatus =
                this.selectedStatus === 'All' ||
                visitor.Status__c === this.selectedStatus;

            return matchesSearch && matchesStatus;
        });
    }

    async handleCheckIn(event) {
        const visitorId = event.currentTarget.dataset.id;

        try {
            await checkInVisitor({ visitorId });
            await refreshApex(this.wiredVisitorsResult);

            this.showToast(
                'Success',
                'Visitor checked in successfully!',
                'success'
            );

        } catch (error) {
            this.showToast(
                'Error',
                error.body?.message || 'Check-in failed.',
                'error'
            );
        }
    }

    async handleCheckOut(event) {
        const visitorId = event.currentTarget.dataset.id;

        try {
            await checkOutVisitor({ visitorId });
            await refreshApex(this.wiredVisitorsResult);

            this.showToast(
                'Success',
                'Visitor checked out successfully!',
                'success'
            );

        } catch (error) {
            this.showToast(
                'Error',
                error.body?.message || 'Check-out failed.',
                'error'
            );
        }
    }

    async handleDelete(event) {
        const visitorId = event.currentTarget.dataset.id;

        const confirmed = window.confirm(
            'Are you sure you want to delete this visitor? This action cannot be undone.'
        );

        if (!confirmed) {
            return;
        }

        try {
            await deleteVisitor({ visitorId });

            if (this.selectedVisitorDetails.Id === visitorId) {
                this.handleCloseDetails();
            }

            await refreshApex(this.wiredVisitorsResult);

            this.showToast(
                'Success',
                'Visitor deleted successfully!',
                'success'
            );

        } catch (error) {
            this.showToast(
                'Error',
                error.body?.message || 'Unable to delete visitor.',
                'error'
            );
        }
    }

    handleViewDetails(event) {
        const visitorId = event.currentTarget.dataset.id;

        const visitor = this.allVisitors.find(
            item => item.Id === visitorId
        );

        if (visitor) {
            this.selectedVisitorDetails = { ...visitor };
            this.showDetails = true;
        } else {
            this.showToast(
                'Error',
                'Visitor details not found.',
                'error'
            );
        }
    }

    handleCloseDetails() {
        this.showDetails = false;
        this.selectedVisitorDetails = {};
    }

    async handleRefresh() {
        if (!this.wiredVisitorsResult) {
            this.showToast(
                'Warning',
                'Visitor data is not ready yet.',
                'warning'
            );
            return;
        }

        this.isLoading = true;

        try {
            await refreshApex(this.wiredVisitorsResult);

            this.showToast(
                'Success',
                'Visitor records refreshed successfully.',
                'success'
            );

        } catch (error) {
            this.showToast(
                'Error',
                error.body?.message || 'Unable to refresh visitors.',
                'error'
            );
        } finally {
            this.isLoading = false;
        }
    }

    handleExportCSV() {
        try {
            console.log('EXPORT BUTTON CLICKED');
            console.log('Visitor count:', this.allVisitors.length);

            if (!this.allVisitors || this.allVisitors.length === 0) {
                this.showToast(
                    'Warning',
                    'No visitor records available to export.',
                    'warning'
                );
                return;
            }

            const headers = [
                'Name',
                'Phone',
                'Email',
                'Purpose',
                'Person to Visit',
                'Status',
                'Check In Time',
                'Check Out Time'
            ];

            const escapeCSV = value => {
                return '"' +
                    String(value ?? '').replace(/"/g, '""') +
                    '"';
            };

            const rows = this.allVisitors.map(visitor => [
                visitor.Name,
                visitor.Phone_Number__c,
                visitor.Email__c,
                visitor.Purpose__c,
                visitor.Person_to_Visit__c,
                visitor.Status__c,
                visitor.Check_In_Time__c,
                visitor.Check_Out_Time__c
            ]);

            const csvContent = [
                headers.map(escapeCSV).join(','),
                ...rows.map(row => row.map(escapeCSV).join(','))
            ].join('\r\n');

            console.log('CSV created:', csvContent.length);

            const downloadLink = this.template.querySelector(
                '[data-id="csvDownload"]'
            );

            console.log('Download link:', downloadLink);

            if (!downloadLink) {
                throw new Error(
                    'CSV download link not found in the HTML template.'
                );
            }

            const dataUrl =
                'data:text/csv;charset=utf-8,\uFEFF' +
                encodeURIComponent(csvContent);

            downloadLink.setAttribute('href', dataUrl);
            downloadLink.setAttribute(
                'download',
                'Visitor_Records.csv'
            );

            downloadLink.click();

            this.showToast(
                'Success',
                'CSV download requested. Check your Downloads folder.',
                'success'
            );

        } catch (error) {
            console.error('CSV EXPORT ERROR:', error);

            this.showToast(
                'Export Failed',
                error.message || 'Unable to export visitor records.',
                'error'
            );
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}
