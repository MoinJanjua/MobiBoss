//
//  CustomRangeViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 13/06/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth

class CustomRangeViewController: UIViewController, UITableViewDelegate, UITableViewDataSource, UITextFieldDelegate {
    
    @IBOutlet weak var tv: UITableView!
    @IBOutlet weak var FromdateTF: UITextField!
    @IBOutlet weak var TodateTF: UITextField!
    @IBOutlet weak var nodataimg: UIImageView!
    
    let db = Firestore.firestore()
    var jobsList: [QueryDocumentSnapshot] = [] // Keeps track of Firestore docs for deletion
    
    let fromDatePicker = UIDatePicker()
    let toDatePicker = UIDatePicker()
    
    var selectedFromDate: Date?
    var selectedToDate: Date?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        tv.delegate = self
        tv.dataSource = self
        
        setupDatePickers()

        // Disable manual typing on text fields
        FromdateTF.delegate = self
        TodateTF.delegate = self

        nodataimg.isHidden = true

        // Show the current month's records by default (1st -> last day of month).
        setDefaultCurrentMonthRange()
    }

    // MARK: - Default Range (Current Month)
    func setDefaultCurrentMonthRange() {
        let calendar = Calendar.current
        let now = Date()

        // First day of the current month
        let components = calendar.dateComponents([.year, .month], from: now)
        guard let firstDay = calendar.date(from: components),
              // Last day of the current month
              let range = calendar.range(of: .day, in: .month, for: now),
              let lastDay = calendar.date(byAdding: .day, value: range.count - 1, to: firstDay) else { return }

        selectedFromDate = firstDay
        selectedToDate = lastDay

        // Reflect the same dates in the pickers and the text fields
        fromDatePicker.date = firstDay
        toDatePicker.date = lastDay
        FromdateTF.text = formatDate(firstDay)
        TodateTF.text = formatDate(lastDay)

        fetchJobsInRange()
    }
    
    // MARK: - Setup Date Pickers
    func setupDatePickers() {
        if #available(iOS 14, *) {
            fromDatePicker.preferredDatePickerStyle = .wheels
            toDatePicker.preferredDatePickerStyle = .wheels
        }
        fromDatePicker.datePickerMode = .date
        toDatePicker.datePickerMode = .date
        
        FromdateTF.inputView = fromDatePicker
        TodateTF.inputView = toDatePicker
        
        // Toolbars with Done buttons
        let toolbar1 = UIToolbar()
        toolbar1.sizeToFit()
        let doneBtn1 = UIBarButtonItem(title: "Done", style: .plain, target: self, action: #selector(fromDoneTapped))
        toolbar1.setItems([UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil), doneBtn1], animated: true)
        FromdateTF.inputAccessoryView = toolbar1
        
        let toolbar2 = UIToolbar()
        toolbar2.sizeToFit()
        let doneBtn2 = UIBarButtonItem(title: "Done", style: .plain, target: self, action: #selector(toDoneTapped))
        toolbar2.setItems([UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil), doneBtn2], animated: true)
        TodateTF.inputAccessoryView = toolbar2
    }
    
    @objc func fromDoneTapped() {
        selectedFromDate = fromDatePicker.date
        FromdateTF.text = formatDate(selectedFromDate!)
        self.view.endEditing(true)
        fetchJobsInRange()
    }
    
    @objc func toDoneTapped() {
        selectedToDate = toDatePicker.date
        TodateTF.text = formatDate(selectedToDate!)
        self.view.endEditing(true)
        fetchJobsInRange()
    }
    
    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MMM-yyyy"
        return formatter.string(from: date)
    }
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        return false // Prevents manual keyboard input
    }
    
    // MARK: - Fetch Data
    func fetchJobsInRange() {
        // Only run query once BOTH dates are picked
        guard let fromDate = selectedFromDate, let toDate = selectedToDate,
              let currentUserId = Auth.auth().currentUser?.uid else { return }
        
        // Adjust times to cover full days (00:00:00 to 23:59:59)
        let calendar = Calendar.current
        let startOfFromDate = calendar.startOfDay(for: fromDate)
        guard let endOfToDate = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: toDate) else { return }
        
        db.collection("RepairJobs")
            .whereField("owner_id", isEqualTo: currentUserId)
            .whereField("date", isGreaterThanOrEqualTo: Timestamp(date: startOfFromDate))
            .whereField("date", isLessThanOrEqualTo: Timestamp(date: endOfToDate))
            .getDocuments { [weak self] (snapshot, error) in
                guard let self = self else { return }
                guard let docs = snapshot?.documents else {
                    print("Error fetching records: \(error?.localizedDescription ?? "unknown error")")
                    DispatchQueue.main.async {
                        self.jobsList = []
                        self.nodataimg.isHidden = false
                        self.tv.reloadData()
                    }
                    return
                }
                
                self.jobsList = docs
                DispatchQueue.main.async {
                    self.nodataimg.isHidden = !self.jobsList.isEmpty
                    self.tv.reloadData()
                }
            }
    }
    
    // MARK: - TableView Methods
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return jobsList.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! CustomRangeTableViewCell
        let data = jobsList[indexPath.row].data()
        
        cell.deviceNamelb.text = data["deviceModel"] as? String ?? "Unknown Device"
        cell.repaireBylb.text = "By: \(data["technicianName"] as? String ?? "N/A")"
        cell.statuslb.text = data["labourPaymentStatus"] as? String ?? "Pending"
        
        let pCost = data["partsCost"] as? Double ?? 0.0
        let lCost = data["labourCost"] as? Double ?? 0.0
        cell.productCost.text = String(format: "Cost: %.0f PKR", pCost)
        cell.labourCostlb.text = String(format: "Labor: %.0f PKR", lCost)
        
        if let timestamp = data["date"] as? Timestamp {
            let formatter = DateFormatter()
            formatter.dateFormat = "dd-MMM-yyyy hh:mm a"
            cell.datelb.text = formatter.string(from: timestamp.dateValue())
        }
        
        
        if data["labourPaymentStatus"] as? String ?? "Pending" == "paid"
        {
            cell.StatusView.backgroundColor = .systemGreen
        }
        else if  data["labourPaymentStatus"] as? String ?? "Pending" == "unpaid"
        {
            cell.StatusView.backgroundColor = .systemRed
        }
        else
        {
            cell.StatusView.backgroundColor = .systemYellow
        }
        
        return cell
    }
    
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 146
    }
    
    // MARK: - Delete Action
    @IBAction func Deletebtntapped(_ sender: Any) {
        guard !jobsList.isEmpty else {
            showAlert(title: "No Data", message: "There are no repair records found within this selected range to delete.")
            return
        }
        
        let alert = UIAlertController(
            title: "Delete \(jobsList.count) Records?",
            message: "Are you sure you want to completely erase these repair jobs? This clean-up process cannot be undone.",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete Permanently", style: .destructive, handler: { [weak self] _ in
            self?.executeBatchDelete()
        }))
        
        present(alert, animated: true)
    }
    
    private func executeBatchDelete() {
        let batch = db.batch()
        
        // Loop through everything shown in the tableview list and stack them into the single batch instruction
        for doc in jobsList {
            batch.deleteDocument(doc.reference)
        }
        
        batch.commit { [weak self] error in
            guard let self = self else { return }
            DispatchQueue.main.async {
                if let err = error {
                    self.showAlert(title: "Error", message: "Failed to delete files: \(err.localizedDescription)")
                } else {
                    self.jobsList.removeAll()
                    self.nodataimg.isHidden = false
                    self.tv.reloadData()
                    
                    let successAlert = UIAlertController(title: "Wiped Successfully", message: "The selected history period has been cleared.", preferredStyle: .alert)
                    successAlert.addAction(UIAlertAction(title: "OK", style: .default, handler: { _ in
                        self.dismiss(animated: true)
                    }))
                    self.present(successAlert, animated: true)
                }
            }
        }
    }
    
    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
