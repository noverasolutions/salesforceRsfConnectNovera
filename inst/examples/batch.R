# Example night batch
# Run with: Rscript batch.R

library(salesforcer)

ok <- tryCatch({ salesforceRsfConnectNovera::sf_connect(); TRUE },
               error = function(e) { message("Salesforce auth failed: ", conditionMessage(e)); FALSE })
if (!ok) quit(status = 1)

ids <- sf_query(soql = "SELECT Id, Name FROM Account LIMIT 10",
                object_name = "Account",
                api_type = "Bulk 2.0")
print(ids)
