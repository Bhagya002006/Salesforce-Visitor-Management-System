
public with sharing class VisitorController {

    public class VisitorPassInfo {
        @AuraEnabled public Id visitorId;
        @AuraEnabled public String visitorName;
        @AuraEnabled public String qrToken;
    }

    public class PurposeCount {
        @AuraEnabled public String purpose;
        @AuraEnabled public Integer count;
    }

    public class VisitorAnalytics {
        @AuraEnabled public Integer totalVisitors;
        @AuraEnabled public Integer registeredVisitors;
        @AuraEnabled public Integer checkedInVisitors;
        @AuraEnabled public Integer checkedOutVisitors;
        @AuraEnabled public Integer visitorsToday;
        @AuraEnabled public List<PurposeCount> purposeCounts;
    }

    // GET ALL VISITORS
    @AuraEnabled(cacheable=true)
    public static List<Visitor__c> getVisitors() {
        return [
            SELECT Id, Name, Phone_Number__c, Email__c,
                   Purpose__c, Person_to_Visit__c,
                   Check_In_Time__c, Check_Out_Time__c,
                   Status__c, QR_Code_Token__c,
                   Appointment_Date_Time__c,
                   Appointment_Status__c
            FROM Visitor__c
            ORDER BY CreatedDate DESC
        ];
    }


@AuraEnabled(cacheable=true)
public static List<Interviewer__c> getInterviewers() {
    return [
        SELECT Id, Name, Interviewer_Email__c
        FROM Interviewer__c
        ORDER BY Name
    ];
}

   
// REGISTER VISITOR
@AuraEnabled
public static Id registerVisitor(
    String visitorName,
    String phone,
    String email,
    String purpose,
    String personToVisit
) {
    return createVisitor(
    visitorName,
    phone,
    email,
    purpose,
    personToVisit,
    null,
    null,
    null
);
}

// REGISTER VISITOR WITH APPOINTMENT
@AuraEnabled
public static Id registerVisitorWithAppointment(
    String visitorName,
    String phone,
    String email,
    String purpose,
    String personToVisit,
    Datetime appointmentDateTime
) {
    return createVisitor(
    visitorName,
    phone,
    email,
    purpose,
    personToVisit,
    null,
    null,
    appointmentDateTime
);
}

// REGISTER VISITOR WITH HOST EMAIL
@AuraEnabled
public static Id registerVisitorWithHostEmail(
    String visitorName,
    String phone,
    String email,
    String purpose,
    String personToVisit,
    String hostEmail,
    Id interviewerId
) {
    return createVisitor(
        visitorName,
        phone,
        email,
        purpose,
        personToVisit,
        hostEmail,
        interviewerId,
        null
    );
}

    private static Id createVisitor(
    String visitorName,
    String phone,
    String email,
    String purpose,
    String personToVisit,
    String hostEmail,
    Id interviewerId,
    Datetime appointmentDateTime
) {
    Visitor__c visitor = new Visitor__c(
    Name = visitorName,
    Phone_Number__c = phone,
    Email__c = email,
    Purpose__c = purpose,
    Person_to_Visit__c = personToVisit,
    Host_Email__c = hostEmail,
    Assigned_Interviewer__c = interviewerId,
    Status__c = 'Registered',
    QR_Code_Token__c = generateQrToken()
);

    if (appointmentDateTime != null) {
        visitor.Appointment_Date_Time__c = appointmentDateTime;
        visitor.Appointment_Status__c = 'Pending';
    }

    try {
        Database.insert(visitor, AccessLevel.SYSTEM_MODE);
    } catch (DmlException e) {
        System.debug(
            LoggingLevel.ERROR,
            'VISITOR INSERT ERROR: ' + e.getMessage()
        );
        throw e;
    }

    sendRegistrationEmail(visitor);

    return visitor.Id;
}
    // GENERATE UNIQUE QR TOKEN
    private static String generateQrToken() {
        return EncodingUtil.convertToHex(
            Crypto.generateAesKey(256)
        );
    }

    // GET VISITOR QR PASS
    @AuraEnabled(cacheable=true)
    public static VisitorPassInfo getVisitorPass(Id visitorId) {
        Visitor__c visitor = [
            SELECT Id, Name, QR_Code_Token__c
            FROM Visitor__c
            WHERE Id = :visitorId
            LIMIT 1
        ];

        VisitorPassInfo result = new VisitorPassInfo();
        result.visitorId = visitor.Id;
        result.visitorName = visitor.Name;
        result.qrToken = visitor.QR_Code_Token__c;

        return result;
    }

    // CHECK IN
  
@AuraEnabled
public static void checkInVisitor(Id visitorId) {
    Visitor__c visitor = [
        SELECT Id, Name, Status__c, Check_In_Time__c,
               Host_Email__c, Purpose__c, Person_to_Visit__c
        FROM Visitor__c
        WHERE Id = :visitorId
        LIMIT 1
    ];

    Boolean shouldNotify = visitor.Status__c != 'Checked In';

    visitor.Status__c = 'Checked In';
    visitor.Check_In_Time__c = System.now();

    update visitor;

    if (shouldNotify) {
        sendHostArrivalNotification(visitor);
    }
}


    // CHECK OUT
    @AuraEnabled
    public static void checkOutVisitor(Id visitorId) {
        Visitor__c visitor = [
            SELECT Id, Status__c, Check_Out_Time__c
            FROM Visitor__c
            WHERE Id = :visitorId
            LIMIT 1
        ];

        visitor.Status__c = 'Checked Out';
        visitor.Check_Out_Time__c = System.now();

        update visitor;
    }

    // UPDATE VISITOR
    @AuraEnabled
    public static void updateVisitor(
        Id visitorId,
        String visitorName,
        String phone,
        String email,
        String purpose,
        String personToVisit
    ) {
        Visitor__c visitor = [
            SELECT Id
            FROM Visitor__c
            WHERE Id = :visitorId
            LIMIT 1
        ];

        visitor.Name = visitorName;
        visitor.Phone_Number__c = phone;
        visitor.Email__c = email;
        visitor.Purpose__c = purpose;
        visitor.Person_to_Visit__c = personToVisit;

        update visitor;
    }


@AuraEnabled
public static void scheduleAppointment(
    Id visitorId,
    Datetime appointmentDateTime
) {
   Boolean isInterviewer = FeatureManagement.checkPermission(
    'Schedule_Visitor_Appointments'
);

Id currentRoleId = UserInfo.getUserRoleId();

Boolean isReceptionist = false;

if (currentRoleId != null) {
    isReceptionist = [
        SELECT COUNT()
        FROM UserRole
        WHERE Id = :currentRoleId
        AND Name = 'Receptionist'
    ] > 0;
}

if (!isInterviewer && !isReceptionist) {
    throw new AuraHandledException(
        'You do not have permission to schedule appointments.'
    );
}
    if (visitorId == null || appointmentDateTime == null) {
        throw new AuraHandledException(
            'Visitor and appointment date/time are required.'
        );
    }

    if (appointmentDateTime <= System.now()) {
        throw new AuraHandledException(
            'Please select a future appointment date and time.'
        );
    }

    List<Visitor__c> visitors = [
        SELECT Id, Appointment_Date_Time__c,
               Appointment_Status__c
        FROM Visitor__c
        WHERE Id = :visitorId
        LIMIT 1
    ];

    if (visitors.isEmpty()) {
        throw new AuraHandledException(
            'Visitor record not found.'
        );
    }

    Visitor__c visitor = visitors[0];
    visitor.Appointment_Date_Time__c = appointmentDateTime;
    visitor.Appointment_Status__c = 'Confirmed';

    Database.update(visitor, AccessLevel.SYSTEM_MODE);
}


    // UPDATE APPOINTMENT STATUS
    @AuraEnabled
    public static void updateAppointmentStatus(
        Id visitorId,
        String appointmentStatus
    ) {
        Set<String> allowedStatuses = new Set<String>{
            'Pending', 'Confirmed', 'Completed', 'Cancelled'
        };

        if (!allowedStatuses.contains(appointmentStatus)) {
            throw new AuraHandledException(
                'Invalid appointment status.'
            );
        }

        Visitor__c visitor = [
            SELECT Id, Appointment_Status__c,
                   Appointment_Date_Time__c,
                   Name, Email__c
            FROM Visitor__c
            WHERE Id = :visitorId
            LIMIT 1
        ];

        visitor.Appointment_Status__c = appointmentStatus;
        update visitor;

        if (appointmentStatus == 'Confirmed') {
            sendAppointmentConfirmation(visitor);
        }
    }

    // DELETE VISITOR
    @AuraEnabled
    public static void deleteVisitor(Id visitorId) {
        Visitor__c visitor = [
            SELECT Id
            FROM Visitor__c
            WHERE Id = :visitorId
            LIMIT 1
        ];

        delete visitor;
    }

    // VISITOR ANALYTICS
    @AuraEnabled(cacheable=true)
    public static VisitorAnalytics getVisitorAnalytics() {
        VisitorAnalytics result = new VisitorAnalytics();

        result.totalVisitors =
            [SELECT COUNT() FROM Visitor__c];

        result.registeredVisitors =
            [SELECT COUNT() FROM Visitor__c
             WHERE Status__c = 'Registered'];

        result.checkedInVisitors =
            [SELECT COUNT() FROM Visitor__c
             WHERE Status__c = 'Checked In'];

        result.checkedOutVisitors =
            [SELECT COUNT() FROM Visitor__c
             WHERE Status__c = 'Checked Out'];

        Datetime startOfToday = Datetime.newInstance(
            Date.today(),
            Time.newInstance(0, 0, 0, 0)
        );

        Datetime startOfTomorrow = startOfToday.addDays(1);

        result.visitorsToday = [
            SELECT COUNT()
            FROM Visitor__c
            WHERE CreatedDate >= :startOfToday
            AND CreatedDate < :startOfTomorrow
        ];

        result.purposeCounts = new List<PurposeCount>();

        for (AggregateResult item : [
            SELECT Purpose__c purposeValue, COUNT(Id) total
            FROM Visitor__c
            GROUP BY Purpose__c
            ORDER BY COUNT(Id) DESC
        ]) {
            PurposeCount row = new PurposeCount();
            row.purpose = (String)item.get('purposeValue');
            row.count = (Integer)item.get('total');

            result.purposeCounts.add(row);
        }

        return result;
    }

    

private static void sendHostArrivalNotification(Visitor__c visitor) {
    if (String.isBlank(visitor.Host_Email__c)) {
        return;
    }

    Messaging.SingleEmailMessage message =
        new Messaging.SingleEmailMessage();

    message.setToAddresses(
        new String[]{visitor.Host_Email__c}
    );

    message.setSubject('Your Visitor Has Arrived');

    message.setPlainTextBody(
        'Hello,\n\n' +
        'Your visitor has arrived at reception.\n\n' +
        'Visitor Name: ' + visitor.Name + '\n' +
        'Purpose: ' + visitor.Purpose__c + '\n' +
        'Person to Visit: ' + visitor.Person_to_Visit__c + '\n' +
        'Arrival Time: ' + String.valueOf(visitor.Check_In_Time__c) +
        '\n\nPlease contact reception if required.'
    );

    sendEmailSafely(message);
}


    // REGISTRATION EMAIL
    private static void sendRegistrationEmail(
        Visitor__c visitor
    ) {
        if (String.isBlank(visitor.Email__c)) {
            return;
        }

        Messaging.SingleEmailMessage message =
            new Messaging.SingleEmailMessage();

        message.setToAddresses(
            new String[]{visitor.Email__c}
        );

        message.setSubject(
            'Visitor Registration Confirmation'
        );

        message.setPlainTextBody(
            'Hello ' + visitor.Name + ',\n\n' +
            'Your visitor registration is successful.\n' +
            'Purpose: ' + visitor.Purpose__c + '\n' +
            'Person to visit: ' +
            visitor.Person_to_Visit__c + '\n\n' +
            'Please show your QR pass at reception.'
        );

        sendEmailSafely(message);
    }


// INTERVIEWER ASSIGNMENT NOTIFICATION
private static void sendAssignmentEmails(
    Visitor__c visitor
) {
    List<String> recipients = new List<String>();

    // Visitor email
    if (String.isNotBlank(visitor.Email__c)) {
        recipients.add(visitor.Email__c);
    }

    // Get assigned interviewer's email
    if (visitor.Assigned_Interviewer__c != null) {
        List<User> interviewers = [
            SELECT Id, Name, Email
            FROM User
            WHERE Id = :visitor.Assigned_Interviewer__c
            LIMIT 1
        ];

        if (!interviewers.isEmpty() &&
            String.isNotBlank(interviewers[0].Email)) {

            recipients.add(interviewers[0].Email);

            System.debug(
                'Assigned interviewer: ' +
                interviewers[0].Name
            );
        }
    }

    if (recipients.isEmpty()) {
        return;
    }

    Messaging.SingleEmailMessage message =
        new Messaging.SingleEmailMessage();

    message.setToAddresses(recipients);

    message.setSubject(
        'Visitor and Interviewer Assignment Confirmation'
    );

    message.setPlainTextBody(
        'Hello,\n\n' +
        'A visitor has been assigned to an interviewer.\n\n' +
        'Visitor Name: ' + visitor.Name + '\n' +
        'Visitor Email: ' + visitor.Email__c + '\n' +
        'Purpose: ' + visitor.Purpose__c + '\n' +
        'Person to Visit: ' + visitor.Person_to_Visit__c + '\n' +
        'Appointment Date and Time: ' +
        String.valueOf(visitor.Appointment_Date_Time__c) +
        '\n\nPlease check the Visitor Management System.'
    );

    sendEmailSafely(message);
}


  
    // APPOINTMENT CONFIRMATION EMAIL
    private static void sendAppointmentConfirmation(
        Visitor__c visitor
    ) {
        if (String.isBlank(visitor.Email__c)) {
            return;
        }

        Messaging.SingleEmailMessage message =
            new Messaging.SingleEmailMessage();

        message.setToAddresses(
            new String[]{visitor.Email__c}
        );

        message.setSubject(
            'Visitor Appointment Confirmed'
        );

        message.setPlainTextBody(
            'Hello ' + visitor.Name + ',\n\n' +
            'Your appointment has been confirmed.\n' +
            'Appointment date and time: ' +
            String.valueOf(visitor.Appointment_Date_Time__c)
        );

        sendEmailSafely(message);
    }

    // INTERVIEWER ASSIGNMENT NOTIFICATION
    private static void sendAssignmentEmails(
        Visitor__c visitor
    ) {
        if (visitor == null) {
            return;
        }

        Interviewer__c interviewer;

        if (visitor.Assigned_Interviewer__c != null) {
            List<Interviewer__c> records = [
                SELECT Id, Name, Interviewer_Email__c
                FROM Interviewer__c
                WHERE Id = :visitor.Assigned_Interviewer__c
                LIMIT 1
            ];

            if (!records.isEmpty()) {
                interviewer = records[0];
            }
        }

        List<Messaging.SingleEmailMessage> messages =
            new List<Messaging.SingleEmailMessage>();

        // Email to visitor
        if (String.isNotBlank(visitor.Email__c)) {
            Messaging.SingleEmailMessage visitorMessage =
                new Messaging.SingleEmailMessage();

            visitorMessage.setToAddresses(
                new String[]{visitor.Email__c}
            );

            visitorMessage.setSubject(
                'Your Interviewer Has Been Assigned'
            );

            visitorMessage.setPlainTextBody(
                'Hello ' + visitor.Name + ',\n\n' +
                'Your interviewer has been assigned.\n' +
                'Interviewer: ' +
                (interviewer != null ? interviewer.Name : 'Not available') +
                '\nPurpose: ' + visitor.Purpose__c +
                '\nAppointment: ' +
                String.valueOf(visitor.Appointment_Date_Time__c)
            );

            messages.add(visitorMessage);
        }

        // Email to interviewer
        if (interviewer != null &&
            String.isNotBlank(interviewer.Interviewer_Email__c)) {

            Messaging.SingleEmailMessage interviewerMessage =
                new Messaging.SingleEmailMessage();

            interviewerMessage.setToAddresses(
                new String[]{interviewer.Interviewer_Email__c}
            );

            interviewerMessage.setSubject(
                'New Visitor Assigned to You'
            );

            interviewerMessage.setPlainTextBody(
                'Hello ' + interviewer.Name + ',\n\n' +
                'A new visitor has been assigned to you.\n' +
                'Visitor: ' + visitor.Name +
                '\nVisitor Email: ' + visitor.Email__c +
                '\nPurpose: ' + visitor.Purpose__c +
                '\nAppointment: ' +
                String.valueOf(visitor.Appointment_Date_Time__c)
            );

            messages.add(interviewerMessage);
        }

        for (Messaging.SingleEmailMessage msg : messages) {
            sendEmailSafely(msg);
        }
    }

    // SEND EMAIL SAFELY
    private static void sendEmailSafely(
        Messaging.SingleEmailMessage message
    ) {
        try {
            Messaging.SendEmailResult[] results =
                Messaging.sendEmail(
                    new Messaging.SingleEmailMessage[]{message},
                    false
                );

            if (results != null && results.size() > 0 &&
                !results[0].isSuccess()) {

                for (Messaging.SendEmailError err :
                     results[0].getErrors()) {
                    System.debug(
                        LoggingLevel.ERROR,
                        'Email sending failed: ' + err.getMessage()
                    );
                }
            }

        } catch (Exception ex) {
            System.debug(
                LoggingLevel.ERROR,
                'Email error: ' + ex.getMessage()
            );
        }
    }
}
