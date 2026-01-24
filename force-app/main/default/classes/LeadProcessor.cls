// DEPRECATED
// BULK INSERT + DEDUPE 
public with sharing class LeadProcessor {
    
    public static LeadBulkResponseDTO processLeadChunk(LeadBulkRequestDTO req){

        List<Lead> leadsToInsert = new List<Lead>();
        List<LeadResultDTO> leadResults = new List<LeadResultDTO>();
        Set<String> incomingIds = new Set<String>();

        for(LeadStagingDTO leadDTO : req.leads){
            incomingIds.add(leadDTO.SourceSystemId);
        }

        System.debug('Incoming IDs Size    : '+incomingIds.size());
        System.debug('Chunk Number    : '+req.chunkNumber);
        Map<String,Lead> existingLeadsMap = new Map<String,Lead>();
        if(req.chunkNumber>1){
            for(Lead l :[SELECT Id,Lead_Integration_Source_Id__c FROM Lead WHERE Lead_Integration_Source_Id__c IN:incomingIds]){
                existingLeadsMap.put(l.Lead_Integration_Source_Id__c,l);
            }
        }
        System.debug('Existing Leads Map Size    : '+existingLeadsMap.size());

        for(LeadStagingDTO d: req.leads){
            LeadResultDTO result = new LeadResultDTO();
            result.SourceSystemId = d.SourceSystemId;
            if(existingLeadsMap.containsKey(result.SourceSystemId)){
                result.Status = 'FAILED';
                result.errorMessage = 'Duplicate Lead based on SourceSystemId';
                result.errorCode = 'DUPLICATE';
                leadResults.add(result);
                continue;
            }

            if(String.isBlank(d.Email)){
                result.Status = 'FAILED';
                result.errorMessage = 'Email is required';
                result.errorCode = 'MISSING_EMAIL';
                leadResults.add(result);
                continue;
            }

            leadsToInsert.add(new Lead(
                Company = d.Company,
                Description = d.Description,
                Email = d.Email,
                FirstName = d.FirstName,
                LastName = d.LastName,
                Phone = d.Phone,
                Lead_Referrer__c = d.Lead_Referrer,
                Lead_Integration_Source_Id__c = d.SourceSystemId,
                Website = d.Website,
                Month_Key__c = d.Month_Key
            ));

            leadResults.add(result);
        }

        Database.SaveResult[] sr = Database.insert(leadsToInsert,false);
        Integer index = 0;
        for(LeadResultDTO r : leadResults){
            if(r.Status == NULL || r.Status =='FAILED'){
                if(sr[index].isSuccess()){
                    r.Status = 'SUCCESS';
                    r.returnedLeadIdl = sr[index].getId();
                
                }else{
                    r.Status = 'FAILED';
                    r.errorMessage = sr[index].getErrors()[0].getMessage();
                }
                index++;
            }
        }

        LeadBulkResponseDTO resp = new LeadBulkResponseDTO();
        resp.batchId = req.batchId;
        resp.chunkNumber = req.chunkNumber;
        resp.chunkStatus = 'PARTIAL';
        resp.leadResults = leadresults;
        
        return resp;
    }
}