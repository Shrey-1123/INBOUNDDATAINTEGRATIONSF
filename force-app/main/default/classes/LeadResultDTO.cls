public with sharing class LeadResultDTO {
    public LeadResultDTO() {

    }
    public String SourceSystemId;
    public String returnedLeadIdl;
    public String Status; // SUCCESS, FAILED
    public String errorCode;
    public String errorMessage;
}