
import { LightningElement, wire } from 'lwc';
import getVisitors from '@salesforce/apex/VisitorController.getVisitors';
import scheduleAppointment from '@salesforce/apex/VisitorController.scheduleAppointment';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

export default class AppointmentScheduler extends LightningElement {
    visitors = [];
    selectedVisitorId = '';
    appointmentDateTime = '';
    isLoading = false;
    wiredVisitorResult;

    @wire(getVisitors)
    wiredVisitors(result) {
        this.wiredVisitorResult = result;

        if (result.data) {
            this.visitors = result.data.map(visitor => ({
                label: visitor.Name,
                value: visitor.Id
            }));
        } else if (result.error) {
    this.showToast(
        'Error',
        result.error.body?.message ||
        result.error.message ||
        'Unable to load visitors.',
        'error'
    );
}
    }

    get visitorOptions() {
        return this.visitors;
    }

    handleVisitorChange(event) {
        this.selectedVisitorId = event.detail.value;
    }

    handleDateTimeChange(event) {
        this.appointmentDateTime = event.target.value;
    }

    async handleSchedule() {
        if (!this.selectedVisitorId || !this.appointmentDateTime) {
            this.showToast(
                'Missing Information',
                'Select a visitor and appointment date/time.',
                'warning'
            );
            return;
        }

        const selectedDate = new Date(this.appointmentDateTime);

        if (selectedDate <= new Date()) {
            this.showToast(
                'Invalid Date',
                'Choose a future appointment date and time.',
                'error'
            );
            return;
        }

        this.isLoading = true;

        try {
            await scheduleAppointment({
                visitorId: this.selectedVisitorId,
                appointmentDateTime: selectedDate.toISOString()
            });

            this.showToast(
                'Success',
                'Appointment scheduled successfully.',
                'success'
            );

            this.selectedVisitorId = '';
            this.appointmentDateTime = '';

            await refreshApex(this.wiredVisitorResult);

        } catch (error) {
            this.showToast(
                'Error',
                error.body?.message || 'Unable to schedule appointment.',
                'error'
            );
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }
}
