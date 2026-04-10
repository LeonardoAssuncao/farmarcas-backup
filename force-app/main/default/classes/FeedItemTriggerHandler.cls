public with sharing class FeedItemTriggerHandler {

    // Simple wrapper to carry info to flow calls
    private class FlowInvocationContext {
        Id caseId;
        Id feedItemId;

        FlowInvocationContext(Id cId, Id fiId) {
            this.caseId = cId;
            this.feedItemId = fiId;
        }
    }

    public static void afterInsert(List<FeedItem> newFeedItems) {

        // 1) Filter only TextPost on Case
        List<FeedItem> caseTextPosts = new List<FeedItem>();

        for (FeedItem fi : newFeedItems) {
            if (fi == null || fi.ParentId == null) continue;

            // Only "Text Post"
            if (fi.Type != 'TextPost') continue;

            // Only when parent is a Case
            if (fi.ParentId.getSObjectType() == Case.sObjectType) {
                caseTextPosts.add(fi);
            }
        }

        if (caseTextPosts.isEmpty()) {
            return;
        }

        // 2) Collect Case and User Ids
        Set<Id> caseIds = new Set<Id>();
        Set<Id> userIds = new Set<Id>();

        for (FeedItem fi : caseTextPosts) {
            caseIds.add(fi.ParentId);
            userIds.add(fi.CreatedById); // "owner" of the post
        }

        // 3) Query Cases
        Map<Id, Case> caseMap = new Map<Id, Case>([
            SELECT Id, Status, PrimeiraRespostaConcluida__c
            FROM Case
            WHERE Id IN :caseIds
        ]);

        // 4) Query Users (to determine internal vs partner)
        Map<Id, User> userMap = new Map<Id, User>([
            SELECT Id, UserType
            FROM User
            WHERE Id IN :userIds
        ]);

        // 5) Prepare changes & flow invocations
        List<Case> casesToUpdate = new List<Case>();
        List<FlowInvocationContext> internalFlowContexts = new List<FlowInvocationContext>();
        List<FlowInvocationContext> partnerFlowContexts = new List<FlowInvocationContext>();

        for (FeedItem fi : caseTextPosts) {
            Case c = caseMap.get(fi.ParentId);
            User u = userMap.get(fi.CreatedById);

            if (c == null || u == null) continue;

            Boolean isPartnerUser = isPartner(u);

            if (!isPartnerUser) {
                // ----------------------------------------------------------
                // INTERNAL USER LOGIC:
                // If PrimeiraRespostaConcluida__c is false → run 2 subflows
                // ----------------------------------------------------------
                if (!c.PrimeiraRespostaConcluida__c) {
                    internalFlowContexts.add(
                        new FlowInvocationContext(c.Id, fi.Id)
                    );
                }
                // If true → do nothing

            } else {
                // ----------------------------------------------------------
                // PARTNER USER LOGIC:
                // If Case.Status = "Closed" or "Resolvido":
                //   - Set Status = "Reaberto"
                //   - Run a subflow
                // ----------------------------------------------------------
                if (c.Status == 'Closed' || c.Status == 'Resolvido') {
                    if (c.Status != 'Reaberto') {
                        c.Status = 'Reaberto';
                        casesToUpdate.add(c);
                    }

                    partnerFlowContexts.add(
                        new FlowInvocationContext(c.Id, fi.Id)
                    );
                }
            }
        }

        // 6) Update Cases (bulk)
        if (!casesToUpdate.isEmpty()) {
            update casesToUpdate;
        }

        // 7) Invoke flows (after DML)
        for (FlowInvocationContext ctx : internalFlowContexts) {
            invokeInternalSubflows(ctx.caseId, ctx.feedItemId);
        }

        for (FlowInvocationContext ctx : partnerFlowContexts) {
            invokePartnerSubflow(ctx.caseId, ctx.feedItemId);
        }
    }

    // Helper: decide if a user is a partner user based on UserType
    // Adjust this list if needed for your org.
    private static Boolean isPartner(User u) {
        if (u == null || String.isBlank(u.UserType)) return false;

        // Typical partner-related user types:
        // "Partner", "PowerPartner", "CSPLitePortal" etc.
        Set<String> partnerTypes = new Set<String>{
            'Partner',
            'PowerPartner',
            'CSPLitePortal',
            'CustomerSuccess',
            'PowerCustomerSuccess'
        };

        return partnerTypes.contains(u.UserType);
    }

    // ------------------------------------------------------------------
    // INTERNAL USER → 2 SUBFLOWS
    // Replace the flow API names and variable names with your own.
    // ------------------------------------------------------------------
    private static void invokeInternalSubflows(Id caseId, Id feedItemId) {
        // Example parameters passed to the flow
        Map<String, Object> params = new Map<String, Object>{
            'CaseId'     => caseId,
            'FeedItemId' => feedItemId
        };

        // TODO: Replace with your real flow API names and input variable names
        // Flow.Interview.Internal_First_Subflow internalFlow1 =
        //     new Flow.Interview.Internal_First_Subflow(params);
        // internalFlow1.start();
        //
        // Flow.Interview.Internal_Second_Subflow internalFlow2 =
        //     new Flow.Interview.Internal_Second_Subflow(params);
        // internalFlow2.start();
    }

    // ------------------------------------------------------------------
    // PARTNER USER → 1 SUBFLOW
    // Replace the flow API name and variable names with your own.
    // ------------------------------------------------------------------
    private static void invokePartnerSubflow(Id caseId, Id feedItemId) {
        Map<String, Object> params = new Map<String, Object>{
            'CaseId'     => caseId,
            'FeedItemId' => feedItemId
        };

        // TODO: Replace with your real flow API name and input variable names
        // Flow.Interview.Partner_Case_Reopen_Subflow partnerFlow =
        //     new Flow.Interview.Partner_Case_Reopen_Subflow(params);
        // partnerFlow.start();
    }
}