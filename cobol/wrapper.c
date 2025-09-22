#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <libcob.h>

// Structure to match COBOL linkage section
typedef struct {
    long long principal;    // 9(10)V99 -> scaled by 100
    long rate;             // 9(3)V99 -> scaled by 100  
    int time_years;        // 9(3)
    int compound_freq;     // 9(2)
    char calc_type;        // X(1)
    long long result_interest;  // 9(12)V99 -> scaled by 100
    long long result_total;     // 9(12)V99 -> scaled by 100
} interest_params_t;

// External COBOL program declaration
extern int INTCALC(void* params);

int main(int argc, char* argv[]) {
    interest_params_t params = {0};
    int result;
    
    // Initialize COBOL runtime
    cob_init(argc, argv);
    
    // Parse command line arguments or use defaults
    if (argc >= 5) {
        // Convert dollars to cents (scale by 100 for COBOL decimal)
        params.principal = (long long)(atof(argv[1]) * 100);
        params.rate = (long)(atof(argv[2]) * 100);
        params.time_years = atoi(argv[3]);
        params.calc_type = argv[4][0];
        
        if (argc >= 6) {
            params.compound_freq = atoi(argv[5]);
        } else {
            params.compound_freq = 1; // Default to annual compounding
        }
    } else {
        // Default demo values
        params.principal = 100000;  // $1000.00
        params.rate = 500;          // 5.00%
        params.time_years = 5;      // 5 years
        params.calc_type = 'C';     // Compound interest
        params.compound_freq = 12;  // Monthly compounding
        
        printf("Usage: %s <principal> <rate> <years> <type[S|C]> [compound_freq]\n", argv[0]);
        printf("Using default values for demo...\n\n");
    }
    
    printf("=== COBOL Interest Calculator ===\n");
    printf("Principal: $%.2f\n", params.principal / 100.0);
    printf("Rate: %.2f%%\n", params.rate / 100.0);
    printf("Time: %d years\n", params.time_years);
    printf("Type: %s\n", (params.calc_type == 'S' || params.calc_type == 's') ? "Simple" : "Compound");
    if (params.calc_type != 'S' && params.calc_type != 's') {
        printf("Compound Frequency: %d times per year\n", params.compound_freq);
    }
    printf("\n");
    
    // Call COBOL program
    result = INTCALC(&params);
    
    if (result == 0) {
        printf("\n=== Results ===\n");
        printf("Interest Earned: $%.2f\n", params.result_interest / 100.0);
        printf("Total Amount: $%.2f\n", params.result_total / 100.0);
        printf("\n=== JSON Output ===\n");
        printf("{\n");
        printf("  \"principal\": %.2f,\n", params.principal / 100.0);
        printf("  \"rate\": %.2f,\n", params.rate / 100.0);
        printf("  \"years\": %d,\n", params.time_years);
        printf("  \"type\": \"%s\",\n", (params.calc_type == 'S' || params.calc_type == 's') ? "simple" : "compound");
        if (params.calc_type != 'S' && params.calc_type != 's') {
            printf("  \"compound_frequency\": %d,\n", params.compound_freq);
        }
        printf("  \"interest_earned\": %.2f,\n", params.result_interest / 100.0);
        printf("  \"total_amount\": %.2f\n", params.result_total / 100.0);
        printf("}\n");
    } else {
        printf("Error: COBOL program returned code %d\n", result);
        return 1;
    }
    
    // Cleanup COBOL runtime
    cob_stop_run(0);
    
    return 0;
}
