public with sharing class LeadAckProcessorQueueable implements Queueable,Database.AllowsCallouts {
    private LeadBulkRequestDTO input;
    private String batchId;
    private Integer chunkNumber;
    private List<LeadResultDTO> Leads;
    private Integer totaChunks;
    private Integer processedRecords;
    private Integer failedRecords;
    private List<LeadResultDTO> LeadResults = new List<LeadResultDTO>();
    public LeadAckProcessorQueueable(LeadBulkRequestDTO input, Integer processedRecords, Integer failedRecords, List<LeadResultDTO> leadResults) {
        this.input = input;
        this.batchId = input.batchId;
        this.chunkNumber = input.chunkNumber;
        this.totaChunks = input.totalChunks;
        this.processedRecords = processedRecords;
        this.failedRecords = failedRecords;
        this.LeadResults = leadResults;

    }

    public void execute(QueueableContext context) {
        // Process the acknowledgment logic here
        LeadBulkResponseDTO responseDto = new LeadBulkResponseDTO();
        responseDto.batchId = this.batchId;
        responseDto.chunkNumber = this.chunkNumber;
        responseDto.chunkStatus = (this.processedRecords > 0) ? 'ACCEPTED' : 'SKIPPED';
        responseDto.processedRecords = this.processedRecords;
        responseDto.failedRecords = this.failedRecords;
        responseDto.leadresults = this.LeadResults;
        System.debug('Lead Results Size: '+ LeadResults.size());

        // Make callout to external system with acknowledgment
        // Example callout (replace with actual endpoint and logic)
        try{
                Http http = new Http();
            HttpRequest request = new HttpRequest();
            request.setEndpoint('callout:JWT_Integration_Service/services/apexrest/lead/ack');
            request.setMethod('POST');
            request.setHeader('Content-Type', 'application/json');
            request.setBody(JSON.serialize(responseDto));
            HttpResponse response = http.send(request);
        // Handle response as needed  
        System.debug('Acknowledgment sent. Response status: ' + response.getStatus());
        }catch(Exception e){
            System.debug('Error in LeadAckProcessorQueueable: '+ e.getMessage());
        }
        
    }
}