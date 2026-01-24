public with sharing class LeadProcessorQueuable implements Queueable {
    private LeadBulkRequestDTO input;
    private String batchId;
    private Integer chunkNumber;
    private List<LeadStagingDTO> Leads;
    private Integer totaChunks;
    private Integer processedRecords = 0;
    private Integer failedRecords = 0;
    private List<LeadResultDTO> LeadResults = new List<LeadResultDTO>();

    public LeadProcessorQueuable(LeadBulkRequestDTO input) {
        this.input = input;
        this.batchId = input.batchId;
        this.chunkNumber = input.chunkNumber;
        this.totaChunks = input.totalChunks;
        this.Leads = input.leads;           
    }

    public void execute(QueueableContext context) {
       Lead_Inbound_Chunk__c chunkRecord = [SELECT Id, Chunk_Status__c FROM Lead_Inbound_Chunk__c WHERE Batch_Id__c = :batchId AND Chunk_Number__c = :chunkNumber LIMIT 1];
        
      Map<String,Lead> existingLeadsMap = new Map<String,Lead>();
        Set<String> incomingIds = new Set<String>();
        for(LeadStagingDTO leadDTO : Leads){
            incomingIds.add(leadDTO.SourceSystemId);
        }
        if(chunkNumber!=null && Integer.valueOf(chunkNumber) >1){
            for(Lead l :[SELECT Id,Lead_Integration_Source_Id__c FROM Lead WHERE Lead_Integration_Source_Id__c IN:incomingIds]){
                existingLeadsMap.put(l.Lead_Integration_Source_Id__c,l);
            }
        }

      List<Lead> leadsToInsert = new List<Lead>();
      List<LeadResultDTO> leadResults = new List<LeadResultDTO>();
      for(LeadStagingDTO leadDto : Leads){
            if(existingLeadsMap.containsKey(leadDto.SourceSystemId)){
                continue;
            }
            if(String.isBlank(leadDto.Email)){
                continue;
            }
          Lead leadRecord = new Lead(
              Company = leadDto.Company,
              Description = leadDto.Description,
              Email = leadDto.Email,
              FirstName = leadDto.FirstName,
              LastName = leadDto.LastName,
              Phone = leadDto.Phone,
              Lead_Referrer__c = leadDto.Lead_Referrer,
              Lead_Integration_Source_Id__c = leadDto.SourceSystemId,
              Website = leadDto.Website,
              Month_Key__c = leadDto.Month_Key,
              Status = 'New'
          );
          LeadResultDTO leadresultdto = new LeadResultDTO();
          leadresultdto.SourceSystemId = leadDto.SourceSystemId;
          leadResults.add(leadresultdto);
          leadsToInsert.add(leadRecord);
        }
        try{
            Database.SaveResult[] sr = Database.insert(leadsToInsert,false);
            
            Integer index = 0;
             for(LeadResultDTO r : leadResults){
                if(r.Status == NULL || r.Status =='FAILED'){
                    if(sr[index].isSuccess()){
                        processedRecords++;
                        r.Status = 'SUCCESS';
                        r.returnedLeadIdl = sr[index].getId();
                    
                    }else{
                        failedRecords++;
                        r.Status = 'FAILED';
                        r.errorMessage = sr[index].getErrors()[0].getMessage();
                    }
                    index++;
                }
            }
            LeadResults = leadResults;
            chunkRecord.Chunk_Status__c = 'COMPLETED';
            update chunkRecord;
            System.debug('LeadProcessorQueuable executed successfully.'+ processedRecords);
        }
        catch(Exception e){
            chunkRecord.Chunk_Status__c = 'FAILED';
            update chunkRecord;
            System.debug('Error: '+e.getMessage());
            System.debug('Stack Trace: '+e.getStackTraceString());
            System.debug('Line Number: '+e.getLineNumber());
            System.debug('Cause: '+e.getCause());
            System.debug('Type: '+e.getTypeName());
            System.debug('Message: '+e.getMessage());
        }

        System.debug('LeadProcessorQueuable executed successfully.'+ processedRecords);
        
        System.enqueueJob(new LeadAckProcessorQueueable(input,processedRecords,failedRecords,LeadResults));

    }
}