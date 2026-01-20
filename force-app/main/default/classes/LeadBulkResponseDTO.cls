public class LeadBulkResponseDTO {
    public String batchId;
    public Integer chunkNumber;
    public String chunkStatus; // ACCEPTED,PARTIAL,SKIPPED
    public Integer processedRecords;
    public Integer failedRecords;
    public List<String> errorMessages;
    public LeadSummaryDTO leadsummary;
    public List<LeadResultDTO> leadresults; 
}