# Salesforce Visitor Management System

## Project Overview

The Salesforce Visitor Management System is a CRM-based application developed to simplify visitor registration, appointment scheduling, and visitor information management.

The system uses Salesforce Apex and Lightning Web Components (LWC) to provide an organized interface for managing visitor activities.

## Technologies Used

- Salesforce CRM
- Apex
- Lightning Web Components (LWC)
- JavaScript
- HTML
- CSS
- SOQL
- Salesforce Reports and Dashboards

## Key Features

- **Visitor Registration:** Register and manage visitor information.
- **Visitor Dashboard:** View and manage visitor records.
- **Appointment Scheduling:** Schedule visitor appointments with date and time.
- **Appointment Status Tracking:** Manage appointment statuses.
- **Visitor Analytics:** Display visitor-related information and analytics.
- **Custom Visitor Object:** Store visitor details using Salesforce custom objects.
- **Access Management:** Configure permissions for different user roles.

## Project Structure

```text
VisitorManagementSystem/
│
├── force-app/
│   └── main/default/
│       ├── classes/
│       │   ├── VisitorController.cls
│       │   └── VisitorControllerTest.cls
│       ├── lwc/
│       │   ├── appointmentScheduler/
│       │   ├── visitorDashboard/
│       │   ├── visitorRegistration/
│       │   └── visitorAnalytics/
│       ├── objects/
│       └── permissionsets/
│
├── manifest/
│   └── package.xml
│
├── scripts/
├── config/
├── sfdx-project.json
└── README.md
```

## Installation and Setup

1. Install Salesforce CLI.
2. Install VS Code and Salesforce Extension Pack.
3. Clone this repository:

```bash
git clone https://github.com/Bhagya002006/Salesforce-Visitor-Management-System.git
```

4. Open the project folder in VS Code.
5. Authorize your Salesforce Developer Org:

```bash
sf org login web
```

6. Set up your Salesforce org and deploy the project metadata:

```bash
sf project deploy start --source-dir force-app
```

## Future Enhancements

- Improve visitor check-in and check-out workflows.
- Enhance dashboard visualizations.
- Improve appointment management.
- Add additional visitor management features.

## Developer

Developed as a Salesforce development project to gain practical experience in Salesforce CRM, Apex, and Lightning Web Components.

## GitHub Repository

[Salesforce Visitor Management System](https://github.com/Bhagya002006/Salesforce-Visitor-Management-System)
