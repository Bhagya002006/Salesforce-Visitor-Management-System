
import { LightningElement } from 'lwc';

import registerVisitorWithHostEmail from
    '@salesforce/apex/VisitorController.registerVisitorWithHostEmail';

import getInterviewers from
    '@salesforce/apex/VisitorController.getInterviewers';

import getVisitorPass from
    '@salesforce/apex/VisitorController.getVisitorPass';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class VisitorRegistration extends LightningElement {

    visitorName = '';
    phone = '';
    email = '';
    purpose = '';
    personToVisit = '';
    hostEmail = '';
    assignedInterviewerId = '';

    interviewerOptions = [];

    isLoading = false;
    visitorId;
    qrImageUrl;
    registeredVisitorName;

    purposeOptions = [
        { label: 'Meeting', value: 'Meeting' },
        { label: 'Interview', value: 'Interview' },
        { label: 'Business', value: 'Business' },
        { label: 'Personal', value: 'Personal' },
        { label: 'Other', value: 'Other' }
    ];

    connectedCallback() {
        this.loadInterviewers();
    }

    async loadInterviewers() {
        try {
            const records = await getInterviewers();

            this.interviewerOptions = records.map(item => ({
                label: item.Name,
                value: item.Id,
                email: item.Interviewer_Email__c
            }));

        } catch (error) {
            this.showToast(
                'Error',
                error?.body?.message || 'Unable to load interviewers.',
                'error'
            );
        }
    }

    handleChange(event) {
        const fieldName = event.target.name;
        const fieldValue = event.detail?.value ?? event.target.value;

        if (fieldName === 'assignedInterviewerId') {
            this.assignedInterviewerId = fieldValue;

            const selected = this.interviewerOptions.find(
                item => item.value === fieldValue
            );

            this.personToVisit = selected ? selected.label : '';
            this.hostEmail = selected ? selected.email : '';

        } else {
            this[fieldName] = fieldValue;
        }
    }

    get hasRegisteredVisitor() {
        return Boolean(this.visitorId);
    }

    async handleRegister() {

        const fields = [
            ...this.template.querySelectorAll(
                'lightning-input, lightning-combobox'
            )
        ];

        const isValid = fields.reduce((valid, field) => {
            field.reportValidity();
            return valid && field.checkValidity();
        }, true);

        if (!isValid) {
            return;
        }

        this.isLoading = true;

        try {
            this.visitorId = await registerVisitorWithHostEmail({
                visitorName: this.visitorName,
                phone: this.phone,
                email: this.email,
                purpose: this.purpose,
                personToVisit: this.personToVisit,
                hostEmail: this.hostEmail,
                interviewerId: this.assignedInterviewerId
            });

            const pass = await getVisitorPass({
                visitorId: this.visitorId
            });

            this.registeredVisitorName = pass.visitorName;

            this.qrImageUrl =
                'https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=' +
                encodeURIComponent(pass.qrToken);

            this.showToast(
                'Registration successful',
                'Visitor registered successfully.',
                'success'
            );

        } catch (error) {
            this.showToast(
                'Registration failed',
                error?.body?.message ||
                error?.message ||
                'Unable to register visitor.',
                'error'
            );

        } finally {
            this.isLoading = false;
        }
    }

    handleUploadFinished() {
        this.showToast(
            'Photo uploaded',
            'Visitor photo was saved to Salesforce Files.',
            'success'
        );
    }

    handleNewRegistration() {

        this.visitorId = undefined;
        this.qrImageUrl = undefined;
        this.registeredVisitorName = undefined;

        this.visitorName = '';
        this.phone = '';
        this.email = '';
        this.purpose = '';
        this.personToVisit = '';
        this.hostEmail = '';
        this.assignedInterviewerId = '';

        this.template
            .querySelectorAll('lightning-input, lightning-combobox')
            .forEach(field => {
                field.value = null;
            });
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
