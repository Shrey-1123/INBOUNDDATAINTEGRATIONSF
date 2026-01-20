@RestResource(urlMapping='/LeadInboundService/*')
global with sharing class LeadInboundService {
    
    @HttpPost
    global static void receive() {
        
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        LeadBulkRequestDTO input = (LeadBulkRequestDTO)JSON.deserialize(
            req.requestBody.toString(),
            LeadBulkRequestDTO.class
        );

        LeadBulkResponseDTO responseDto;

        // Idempotency check
        if([SELECT COUNT() FROM Lead_Inbound_Chunk__c WHERE Batch_Id__c = :input.batchId AND Chunk_Number__c = :input.chunkNumber]>0){
            responseDto =  LeadAckUtil.buildSkippedAck(input);
        }

        insert new Lead_Inbound_Chunk__c(
            Batch_Id__c = input.batchId,
            Chunk_Number__c = input.chunkNumber,
            Chunk_Status__c = 'RECEIVED'
            
        );

        responseDto= LeadProcessor.processLeadChunk(input);

        update new Lead_Inbound_Chunk__c(
            Batch_Id__c = input.batchId,
            Chunk_Number__c = input.chunkNumber,
            Chunk_Status__c = 'COMPLETED'
        );
        
        res.statusCode = 200;
        res.responseBody = Blob.valueOf(JSON.serialize(input));
    }
}