
import { LightningElement, wire } from 'lwc';

import getVisitorAnalytics
    from '@salesforce/apex/VisitorController.getVisitorAnalytics';

import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class VisitorAnalytics extends LightningElement {

    analytics;
    wiredResult;
    error;
    isLoading = false;

    @wire(getVisitorAnalytics)
    wiredAnalytics(result) {
        this.wiredResult = result;

        if (result.data) {
            this.analytics = result.data;
            this.error = undefined;
        } else if (result.error) {
            this.error = result.error;
            this.analytics = undefined;
        }
    }

    get purposeRows() {
        const rows = this.analytics?.purposeCounts || [];

        const maxCount = Math.max(
            1,
            ...rows.map(item => Number(item.count) || 0)
        );

        return rows.map((item, index) => {
            const count = Number(item.count) || 0;
            const percentage = (count / maxCount) * 100;

            return {
                key: `${item.purpose || 'Other'}-${index}`,
                purpose: item.purpose || 'Not specified',
                count,
                barStyle: `width: ${percentage}%;`
            };
        });
    }

    get statusRows() {
        if (!this.analytics) {
            return [];
        }

        const statuses = [
            {
                label: 'Registered',
                count: Number(this.analytics.registeredVisitors) || 0
            },
            {
                label: 'Checked In',
                count: Number(this.analytics.checkedInVisitors) || 0
            },
            {
                label: 'Checked Out',
                count: Number(this.analytics.checkedOutVisitors) || 0
            }
        ];

        const maxCount = Math.max(
            1,
            ...statuses.map(item => item.count)
        );

        return statuses.map((item, index) => ({
            key: `${item.label}-${index}`,
            label: item.label,
            count: item.count,
            barStyle: `width: ${(item.count / maxCount) * 100}%;`
        }));
    }

    async handleRefresh() {
        this.isLoading = true;

        try {
            await refreshApex(this.wiredResult);
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Refresh failed',
                    message: error?.body?.message ||
                        'Unable to refresh analytics.',
                    variant: 'error'
                })
            );
        } finally {
            this.isLoading = false;
        }
    }
}
