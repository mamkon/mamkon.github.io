/* =====================================================================
   02  Extract: land the analysis exports in staging  |  SQL Server 2019+ (T-SQL)

   Set @DataFolder to the folder holding the CSVs from ../data, on a path the
   SQL Server service account can read. BULK INSERT with FORMAT = 'CSV' needs
   SQL Server 2017 or later.

   Azure SQL Database cannot read local files: upload the CSVs to Blob Storage,
   create an EXTERNAL DATA SOURCE, and add DATA_SOURCE = '<name>' to each
   BULK INSERT below (the file name then becomes the blob path).
   ===================================================================== */

DECLARE @DataFolder NVARCHAR(260) = N'C:\BatchQualityReview\data\';
DECLARE @sql NVARCHAR(MAX);

TRUNCATE TABLE stg.batches;
TRUNCATE TABLE stg.predictions;
TRUNCATE TABLE stg.review_queue;
TRUNCATE TABLE stg.cv_results;

SET @sql = N'
BULK INSERT stg.batches      FROM ''' + @DataFolder + N'batches.csv''      WITH (FORMAT = ''CSV'', FIRSTROW = 2, CODEPAGE = ''65001'', TABLOCK);
BULK INSERT stg.predictions  FROM ''' + @DataFolder + N'predictions.csv''  WITH (FORMAT = ''CSV'', FIRSTROW = 2, CODEPAGE = ''65001'', TABLOCK);
BULK INSERT stg.review_queue FROM ''' + @DataFolder + N'review_queue.csv'' WITH (FORMAT = ''CSV'', FIRSTROW = 2, CODEPAGE = ''65001'', TABLOCK);
BULK INSERT stg.cv_results   FROM ''' + @DataFolder + N'cv_results.csv''   WITH (FORMAT = ''CSV'', FIRSTROW = 2, CODEPAGE = ''65001'', TABLOCK);';
EXEC sys.sp_executesql @sql;

/* Landing check: expect 6,497 / 5,200 / 1,300 / 40 */
SELECT 'stg.batches' AS staging_table, COUNT(*) AS rows_landed FROM stg.batches
UNION ALL SELECT 'stg.predictions',  COUNT(*) FROM stg.predictions
UNION ALL SELECT 'stg.review_queue', COUNT(*) FROM stg.review_queue
UNION ALL SELECT 'stg.cv_results',   COUNT(*) FROM stg.cv_results;
GO
