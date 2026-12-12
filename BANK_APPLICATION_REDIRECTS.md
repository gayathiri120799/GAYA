# Bank Bridge India — Official bank application redirects

The eligibility result now has an **Apply Now — Open Official Bank Application** action.

## Behaviour

1. If the user selected a bank earlier, the redirect uses that bank.
2. If no bank was selected, the redirect uses the lowest indicative-rate bank from the current comparison.
3. The loan type is used to select a verified bank product/application page where one is configured.
4. Where no direct loan form has been confirmed, the app opens the bank's official website already recorded in the bank catalogue. The user must select the loan product there.
5. Bank Bridge India does not transmit applicant name, Aadhaar, phone OTP, PAN, documents, or loan amount to the bank URL.
6. The bank performs its own KYC, application submission, eligibility assessment, and approval.

## Direct official application/product pages configured

| Bank | Loan type | Official page |
|---|---|---|
| State Bank of India | Personal | https://sbi.bank.in/web/personal-banking/loans/personal-loans |
| HDFC Bank | Personal | https://applyonline.hdfcbank.com/personal-loans.html |
| Axis Bank | Personal | https://www.axis.bank.in/loans/personal-loan |
| ICICI Bank | Personal | https://www.icici.bank.in/personal-banking/loans/personal-loan/application-process |
| Union Bank of India | Loan catalogue / online application | https://www.unionbankofindia.bank.in/en/listing/online-loan-application |
| Canara Bank | Retail loan pre-filled application | https://canarites.canarabank.bank.in/PrefilledAppRetail/LoginPage.aspx |
| Central Bank of India | Online loan application | https://centralbank.bank.in/en/Apply_Online |
| Indian Overseas Bank | Apply Loan Online | https://www.iob.in/Apply-Online |
| Indian Bank | Customer online services / Online Loans | https://apps.indianbank.in/ibapps/ |

## Fallback

For other loan types and banks without a confirmed product-specific application URL, the redirect opens the official bank website URL in the bank catalogue. It does not label that homepage as a direct application form.

## Important

- Interest rates shown in Bank Bridge India are indicative/demo values and must be checked with the lender.
- A redirect does not mean an application was submitted or approved.
- The bank may require its own mobile OTP, Aadhaar authentication/eSign, PAN, documents, existing bank account, app login, or branch visit.
- Bank Bridge India phone OTP is only for Bank Bridge India account/mobile verification. It is not bank KYC or Aadhaar authentication.
- Never enter bank passwords, card PINs, CVV, or OTPs into Bank Bridge India.
