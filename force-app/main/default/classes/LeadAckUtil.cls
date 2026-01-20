public with sharing class LeadAckUtil {
    
    public static LeadBulkResponseDTO buildSkippedAck(LeadBulkRequestDTO req){

        LeadBulkResponseDTO resp = new LeadBulkResponseDTO();
        resp.batchId = req.batchId;
        resp.chunkNumber = req.chunkNumber;
        resp.chunkStatus = 'SKIPPED';
        resp.leadResults = new List<LeadResultDTO>();
        
        LeadSummaryDTO summary = new LeadSummaryDTO();
        summary.total = req.leads.size();
        summary.failed = req.leads.size();
        summary.success = 0;

        resp.leadsummary = summary;
        resp.leadresults = new List<LeadResultDTO>();

        for(LeadStagingDTO l : req.leads){
            LeadResultDTO result = new LeadResultDTO();
            result.SourceSystemId = l.SourceSystemId;
            result.Status = 'SKIPPED';
            result.errorMessage = 'Chunk already processed';
            result.errorCode = 'CHUNK_SKIPPED';
            resp.leadresults.add(result);
        }
        return resp;
    }
}