@IsTest
private class VisitorControllerTest {

    @IsTest
    static void testVisitorManagement() {
        Test.startTest();

        Id visitorId = VisitorController.registerVisitor(
            'Test Visitor',
            '9876543210',
            'testvisitor@gmail.com',
            'Meeting',
            'HR Manager'
        );

        System.assertNotEquals(null, visitorId, 'Visitor should be registered.');

        List<Visitor__c> visitors = VisitorController.getVisitors();
        System.assert(visitors.size() > 0, 'Visitor list should not be empty.');

        VisitorController.updateVisitor(
            visitorId,
            'Updated Visitor',
            '9876543211',
            'updated@gmail.com',
            'Interview',
            'Manager'
        );

        Visitor__c updatedVisitor = [
            SELECT Id, Name, Phone_Number__c, Email__c, Purpose__c,
                   Person_to_Visit__c, Status__c, QR_Code_Token__c
            FROM Visitor__c
            WHERE Id = :visitorId
        ];

        System.assertEquals('Updated Visitor', updatedVisitor.Name);
        System.assertEquals('9876543211', updatedVisitor.Phone_Number__c);
        System.assertNotEquals(null, updatedVisitor.QR_Code_Token__c);

        VisitorController.checkInVisitor(visitorId);

        Visitor__c checkedInVisitor = [
            SELECT Status__c, Check_In_Time__c
            FROM Visitor__c
            WHERE Id = :visitorId
        ];

        System.assertEquals('Checked In', checkedInVisitor.Status__c);
        System.assertNotEquals(null, checkedInVisitor.Check_In_Time__c);

        VisitorController.checkOutVisitor(visitorId);

        Visitor__c checkedOutVisitor = [
            SELECT Status__c, Check_Out_Time__c
            FROM Visitor__c
            WHERE Id = :visitorId
        ];

        System.assertEquals('Checked Out', checkedOutVisitor.Status__c);
        System.assertNotEquals(null, checkedOutVisitor.Check_Out_Time__c);

        VisitorController.deleteVisitor(visitorId);

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Visitor__c WHERE Id = :visitorId],
            'Visitor should be deleted.'
        );

        Test.stopTest();
    }

    @IsTest
    static void testAppointmentQrAndAnalytics() {
        Datetime appointmentTime = System.now().addDays(2);

        Test.startTest();

        Id visitorId = VisitorController.registerVisitorWithAppointment(
            'Appointment Visitor',
            '9876500000',
            'appointment@example.com',
            'Business',
            'Director',
            appointmentTime
        );

        VisitorController.VisitorPassInfo passInfo =
            VisitorController.getVisitorPass(visitorId);

        VisitorController.VisitorAnalytics analytics =
            VisitorController.getVisitorAnalytics();

        VisitorController.updateAppointmentStatus(visitorId, 'Confirmed');

        Test.stopTest();

        System.assertEquals(visitorId, passInfo.visitorId);
        System.assertNotEquals(null, passInfo.qrToken);
        System.assertEquals('Appointment Visitor', passInfo.visitorName);
        System.assert(analytics.totalVisitors > 0);
        System.assert(analytics.visitorsToday > 0);

        Visitor__c saved = [
            SELECT Appointment_Date_Time__c, Appointment_Status__c
            FROM Visitor__c
            WHERE Id = :visitorId
        ];

        System.assertEquals(appointmentTime, saved.Appointment_Date_Time__c);
        System.assertEquals('Confirmed', saved.Appointment_Status__c);
    }
}