@RestResource(urlMapping='/lead/bulk')
global with sharing class LeadInboundService {
    
    @HttpPost
    global static void receive() {
        
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        LeadBulkRequestDTO input = (LeadBulkRequestDTO)JSON.deserialize(
            req.requestBody.toString(),
            LeadBulkRequestDTO.class
        );

        

        // Idempotency check
        // if([SELECT COUNT() FROM Lead_Inbound_Chunk__c WHERE Batch_Id__c = :input.batchId AND Chunk_Number__c = :input.chunkNumber]>0){
        //     responseDto =  LeadAckUtil.buildSkippedAck(input);
        // }
        Lead_Inbound_Chunk__c chunkRecord = new Lead_Inbound_Chunk__c(
            Batch_Id__c = input.batchId,
            Chunk_Number__c = input.chunkNumber,
            Chunk_Status__c = 'RECEIVED'
            
        );
        insert chunkRecord;
        
        System.enqueueJob(new LeadProcessorQueuable(input));

        //responseDto= LeadProcessor.processLeadChunk(input);

        // update new Lead_Inbound_Chunk__c(
        //     Id = chunkRecord.Id,
        //     Batch_Id__c = input.batchId,
        //     Chunk_Number__c = input.chunkNumber,
        //     Chunk_Status__c = 'COMPLETED'
        // );

        LeadBulkResponseDTO responseDto = new LeadBulkResponseDTO();
        responseDTO.batchId = input.batchId;
        responseDTO.chunkNumber = input.chunkNumber;
        responseDTO.chunkStatus = 'PROCESSING';
        
        res.statusCode = 200;
        res.responseBody = Blob.valueOf(JSON.serialize(responseDto));
    }
}