//
//  EmployeesHistoryViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 08/03/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth

class EmployeesHistoryViewController: UIViewController {

    @IBOutlet weak var tv: UITableView!
    @IBOutlet weak var FromdateTF: UITextField!
    @IBOutlet weak var TodateTF: UITextField!
    
    // MARK: - Variables
    var selectedEmployeeId: String? // Pass this from the previous screen
    var selectedEmployeeName: String? 
    var payments: [EmployeePayment] = []
    let db = Firestore.firestore()
    var snapshotListener: ListenerRegistration?
    
    let fromDatePicker = UIDatePicker()
    let toDatePicker = UIDatePicker()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        setupDatePickers()
        setDefaultDates()
        fetchPaymentHistory()
    }
    
    private func setupTableView() {
        tv.delegate = self
        tv.dataSource = self
    }

    // MARK: - Data Fetching
    func fetchPaymentHistory() {
        guard let empId = selectedEmployeeId else { return }
        
        // Remove existing listener if dates change
        snapshotListener?.remove()
        
        // Convert picker dates to start/end of day Timestamps
        let startTimestamp = Timestamp(date: Calendar.current.startOfDay(for: fromDatePicker.date))
        let endDay = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: toDatePicker.date))!
        let endTimestamp = Timestamp(date: endDay)

        // Load ALL of this employee's rows (not only the selected range): the
        // "Amount Owed" / "Balance" of every row is recalculated from the full
        // history in date order, so it always matches the previous row even if
        // a job was edited, deleted or entered with an older date later on.
        // Stored snapshot values are no longer used for display; no data is changed.
        snapshotListener = db.collection("EmployeePayments")
            .whereField("employeeId", isEqualTo: empId)
            .addSnapshotListener { [weak self] (snapshot, error) in
                guard let self = self else { return }
                
                if let error = error {
                    print("Error fetching history: \(error.localizedDescription)")
                    return
                }
                
                // Raw rows, oldest first. Same-time rows are ordered by document id
                // so the order (and the numbers) are stable between reloads.
                let raw = (snapshot?.documents ?? []).map { doc -> (id: String, data: [String: Any], date: Date) in
                    let data = doc.data()
                    let date = (data["date"] as? Timestamp)?.dateValue() ?? Date()
                    return (doc.documentID, data, date)
                }.sorted { ($0.date, $0.id) < ($1.date, $1.id) }

                var running = 0.0
                var all: [EmployeePayment] = []
                for row in raw {
                    let amount = row.data["amountPaid"] as? Double ?? 0.0
                    let before = running
                    running += amount
                    all.append(EmployeePayment(id: row.id,
                                               amount: amount,
                                               date: row.date,
                                               note: row.data["note"] as? String ?? "",
                                               employeeId: row.data["employeeId"] as? String ?? "",
                                               totalOwedAtTime: before,
                                               remainingBalance: running,
                                               type: row.data["type"] as? String ?? ""))
                }

                // Apply the selected date range, most recent first.
                self.payments = all
                    .filter { $0.date >= startTimestamp.dateValue() && $0.date < endTimestamp.dateValue() }
                    .reversed()
                
                DispatchQueue.main.async {
                    self.tv.reloadData()
                }
            }
    }

    // MARK: - Date Picker Setup
    private func setupDatePickers() {
        fromDatePicker.datePickerMode = .date
        toDatePicker.datePickerMode = .date
        if #available(iOS 14, *) {
            fromDatePicker.preferredDatePickerStyle = .wheels
            toDatePicker.preferredDatePickerStyle = .wheels
        }

        FromdateTF.inputView = fromDatePicker
        TodateTF.inputView = toDatePicker

        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let doneBtn = UIBarButtonItem(title: "Done", style: .plain, target: self, action: #selector(donePicker))
        toolbar.setItems([doneBtn], animated: true)
        
        FromdateTF.inputAccessoryView = toolbar
        TodateTF.inputAccessoryView = toolbar
    }

    @objc func donePicker() {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        FromdateTF.text = formatter.string(from: fromDatePicker.date)
        TodateTF.text = formatter.string(from: toDatePicker.date)
        self.view.endEditing(true)
        fetchPaymentHistory()
    }

    private func setDefaultDates() {
        let calendar = Calendar.current
        let now = Date()
        let components = calendar.dateComponents([.year, .month], from: now)
        if let firstDay = calendar.date(from: components) {
            fromDatePicker.date = firstDay
            let formatter = DateFormatter()
            formatter.dateFormat = "dd-MM-yyyy"
            FromdateTF.text = formatter.string(from: firstDay)
        }
        toDatePicker.date = now
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        TodateTF.text = formatter.string(from: now)
    }

    @IBAction func backBtnTapped(_ sender: Any) {
        self.dismiss(animated: true)
    }
    
    
    @IBAction func printBtnTapped(_ sender: Any)
    {
        guard !payments.isEmpty else {
            let alert = UIAlertController(title: "No Data", message: "There are no payments to print.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MMM-yyyy"
        let fromDateStr = formatter.string(from: fromDatePicker.date)
        let toDateStr = formatter.string(from: toDatePicker.date)
        let totalAmount = payments.reduce(0) { $0 + $1.amount }
        let empName = selectedEmployeeName ?? "Employee" // Fallback if name is nil

        var tableRows = ""
        let rowFormatter = DateFormatter()
        rowFormatter.dateFormat = "dd-MMM-yyyy hh:mm a"

        for payment in payments {
            tableRows += """
            <tr>
                <td>\(rowFormatter.string(from: payment.date))</td>
                <td>\(payment.note)</td>
                <td style="text-align: right;">PKR \(String(format: "%.2f", payment.amount))</td>
            </tr>
            """
        }

        let htmlString = """
        <html>
        <head>
            <style>
                body { font-family: 'Helvetica', sans-serif; padding: 20px; color: #333; }
                .header { text-align: center; border-bottom: 2px solid #4A90E2; padding-bottom: 10px; margin-bottom: 20px; }
                .shop-name { font-size: 26px; font-weight: bold; color: #4A90E2; }
                .report-title { font-size: 16px; color: #555; margin-top: 5px; text-transform: uppercase; letter-spacing: 1px; }
                
                .info-section { margin-bottom: 25px; width: 100%; display: flex; justify-content: space-between; }
                .info-box { font-size: 14px; line-height: 1.6; }
                .highlight { color: #4A90E2; font-weight: bold; }
                
                table { width: 100%; border-collapse: collapse; margin-top: 10px; }
                th { background-color: #4A90E2; color: white; padding: 12px 10px; text-align: left; font-size: 13px; }
                td { padding: 10px; border-bottom: 1px solid #eee; font-size: 12px; }
                .total-row { font-weight: bold; background-color: #f9f9f9; font-size: 14px; }
                
                .signature-section { margin-top: 50px; display: flex; justify-content: space-between; }
                .sig-line { border-top: 1px solid #333; width: 200px; text-align: center; padding-top: 5px; font-size: 12px; }
                .footer { margin-top: 40px; text-align: center; font-size: 10px; color: #aaa; }
            </style>
        </head>
        <body>
            <div class="header">
                <div class="shop-name">MosamPOS Solutions</div>
                <div class="report-title">Employee Payment Voucher</div>
            </div>
            
            <div class="info-section">
                <div class="info-box">
                    <strong>Employee:</strong> <span class="highlight">\(empName)</span><br>
                    <strong>Date Range:</strong> \(fromDateStr) to \(toDateStr)
                </div>
                <div style="text-align: right; font-size: 12px;">
                    <strong>Printed On:</strong> \(rowFormatter.string(from: Date()))
                </div>
            </div>

            <table>
                <thead>
                    <tr>
                        <th>Transaction Date</th>
                        <th>Payment Note</th>
                        <th style="text-align: right;">Amount (PKR)</th>
                    </tr>
                </thead>
                <tbody>
                    \(tableRows)
                    <tr class="total-row">
                        <td colspan="2" style="text-align: right; border-bottom: none;">NET TOTAL PAID:</td>
                        <td style="text-align: right; border-bottom: none; color: #4A90E2;">PKR \(String(format: "%.2f", totalAmount))</td>
                    </tr>
                </tbody>
            </table>

            <div class="signature-section">
                <div class="sig-line">Manager Signature</div>
                <div style="width: 100px;"></div>
                <div class="sig-line">Employee Signature</div>
            </div>

            <div class="footer">
                © 2026  MosamPOS Mobile Solutions - Automated Payroll Record
            </div>
        </body>
        </html>
        """

        let printController = UIPrintInteractionController.shared
        let printInfo = UIPrintInfo(dictionary: nil)
        printInfo.outputType = .general
        printInfo.jobName = "Voucher_\(empName)"
        printController.printInfo = printInfo

        let formatterPrint = UIMarkupTextPrintFormatter(markupText: htmlString)
        formatterPrint.perPageContentInsets = UIEdgeInsets(top: 36, left: 36, bottom: 36, right: 36)
        printController.printFormatter = formatterPrint

        printController.present(animated: true, completionHandler: nil)
    }
    
    
    deinit {
        snapshotListener?.remove()
    }
}

extension EmployeesHistoryViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return payments.count
    }
    
    // Turns a running-balance number into a readable label.
    //   > 0  -> employee is in Advance (owner overpaid)
    //   < 0  -> owner still owes the employee (Balance / To Pay)
    //   == 0 -> settled
    private func balanceText(prefix: String, value: Double) -> String {
        let rounded = value.rounded()
        if rounded > 0 {
            return String(format: "%@ Advance PKR %.2f", prefix, value)
        } else if rounded < 0 {
            return String(format: "%@ PKR %.2f", prefix, abs(value))
        } else {
            return "\(prefix) Settled"
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! LumSumHistoryTableViewCell
        let payment = payments[indexPath.row]
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MMM-yyyy hh:mm a"
        
        // amountPaid: positive = cash paid to employee, negative = amount owed
        // to the employee (job earnings / monthly salary due).
        if payment.amount >= 0 {
            cell.amountlb.text = String(format: "PKR %.2f", payment.amount)
        } else {
            cell.amountlb.text = String(format: "PKR %.2f", abs(payment.amount))
        }
        cell.datelb.text = formatter.string(from: payment.date)
        cell.commentslb.text = "Note: \(payment.note)"

        // Balance the employee stood at BEFORE this transaction.
        cell.ownAmountAtTimelb.text = balanceText(prefix: "", value: payment.totalOwedAtTime)
        // Balance AFTER this transaction.
        cell.balanceAmountlb.text = balanceText(prefix: "", value: payment.remainingBalance)

        // Highlight the whole cell on the days the owner actually paid the employee
        // (salary payment or advance), so they stand out while scrolling.
        // Always set both branches because cells are reused.
        let bgcolour = UIColor(red: 67.0/255, green: 67.0/255, blue: 67.0/255, alpha: 1.0)
        let paidHighlight = UIColor.systemGreen.withAlphaComponent(0.5)
        let bgColor: UIColor = payment.isCashPaid ? paidHighlight : bgcolour
        cell.bgview.backgroundColor = bgColor
        //cell.contentView.backgroundColor = bgColor

        return cell
    }
    
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let payment = payments[indexPath.row]
            
            let alert = UIAlertController(title: "Delete Payment?",
                                          message: "This will remove the payment record of PKR \(payment.amount). This will increase the employee's pending balance. Continue?",
                                          preferredStyle: .alert)
            
            let deleteAction = UIAlertAction(title: "Delete", style: .destructive) { _ in
                // Updated to delete from EmployeePayments collection
                self.db.collection("EmployeePayments").document(payment.id).delete { error in
                    if let error = error {
                        print("Error deleting: \(error.localizedDescription)")
                    }
                }
            }
            
            alert.addAction(deleteAction)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(alert, animated: true)
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 134
    }
}
