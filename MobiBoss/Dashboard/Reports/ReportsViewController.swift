//
//  ReportsViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 09/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth

class ReportsViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    @IBOutlet weak var fromDateTF: UITextField!
    @IBOutlet weak var ToDateTF: UITextField!
    @IBOutlet weak var SelelctEmployeeDD: DropDown!
    @IBOutlet weak var employeeProfit: UILabel!
    @IBOutlet weak var ShopeProfit: UILabel!
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var nodataImage: UIImageView!

    let db = Firestore.firestore()
    var employeesList: [Employee] = []
    var filteredJobs: [RepairJob] = []
    var selectedTechnicianId: String = ""
    
    // Date Pickers
    let fromDatePicker = UIDatePicker()
    let toDatePicker = UIDatePicker()

    override func viewDidLoad() {
        super.viewDidLoad()
        self.nodataImage.isHidden = true
        setupTable()
        setupDatePickers()
        fetchEmployees()
    }

    // MARK: - Setup UI
    func setupTable() {
        tableView.delegate = self
        tableView.dataSource = self
    }

    func setupDatePickers() {
            // Configure Date Picker appearance
            if #available(iOS 13.4, *) {
                fromDatePicker.preferredDatePickerStyle = .wheels
                toDatePicker.preferredDatePickerStyle = .wheels
            }
            fromDatePicker.datePickerMode = .date
            toDatePicker.datePickerMode = .date

            // --- NEW: Default Date Logic ---
            let calendar = Calendar.current
            let now = Date()
            
            // Calculate 1st day of current month
            let components = calendar.dateComponents([.year, .month], from: now)
            if let firstDayOfMonth = calendar.date(from: components) {
                fromDatePicker.date = firstDayOfMonth
            }
            
            // Set "To" date to today
            toDatePicker.date = now
            
            // Display default dates in text fields
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            fromDateTF.text = formatter.string(from: fromDatePicker.date)
            ToDateTF.text = formatter.string(from: toDatePicker.date)
            // -------------------------------

            // Assign to text fields
            fromDateTF.inputView = fromDatePicker
            ToDateTF.inputView = toDatePicker

            // Add "Done" button to toolbars
            let toolbar = UIToolbar()
            toolbar.sizeToFit()
            let doneBtn = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(donePressed))
            toolbar.setItems([doneBtn], animated: true)

            fromDateTF.inputAccessoryView = toolbar
            ToDateTF.inputAccessoryView = toolbar
        }

    @objc func donePressed() {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        
        if fromDateTF.isFirstResponder {
            fromDateTF.text = formatter.string(from: fromDatePicker.date)
        } else {
            ToDateTF.text = formatter.string(from: toDatePicker.date)
        }
        
        view.endEditing(true)
        fetchReportData() // Refresh data whenever a date changes
    }

    // MARK: - Data Fetching
    func fetchEmployees() {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        db.collection("Employees").whereField("owner_id", isEqualTo: ownerID).getDocuments { (snapshot, _) in
            if let docs = snapshot?.documents {
                self.employeesList = docs.compactMap { doc -> Employee? in
                    let data = doc.data()
                    return Employee(id: doc.documentID, name: data["name"] as? String ?? "", category: "", shareValue: "", contact: "", joinDate: Date())
                }
                self.SelelctEmployeeDD.optionArray = self.employeesList.map { $0.name }
                self.SelelctEmployeeDD.didSelect { (name, index, id) in
                    self.SelelctEmployeeDD.text = name
                    self.selectedTechnicianId = self.employeesList[index].id
                    self.fetchReportData()
                }
            }
        }
    }

    
    func fetchReportData() {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        
        let selectedName = SelelctEmployeeDD.text ?? ""
        if selectedName.isEmpty { return }

        let startTimestamp = Timestamp(date: fromDatePicker.date)
        let endTimestamp = Timestamp(date: toDatePicker.date.addingTimeInterval(86400))

        var query = db.collection("RepairJobs")
            .whereField("owner_id", isEqualTo: ownerID)
            .whereField("date", isGreaterThanOrEqualTo: startTimestamp)
            .whereField("date", isLessThanOrEqualTo: endTimestamp)
        
        query = query.whereField("technicianName", isEqualTo: selectedName)

        query.getDocuments { (snapshot, error) in
            if let err = error {
                print("Error: \(err.localizedDescription)")
                return
            }

            var totalEmpProfit = 0.0
            var totalShopProfit = 0.0

            guard let documents = snapshot?.documents else {
                self.filteredJobs = []
                self.updateUI(totalEmp: 0, totalShop: 0)
                return
            }

            self.filteredJobs = documents.compactMap { doc -> RepairJob? in
                let data = doc.data()
                
                // 1. Extract raw values
                let rawEmpProf = data["employeeProfit"] as? Double ?? 0.0
                let shopProf = data["totalProfitCost"] as? Double ?? 0.0
                let labStatus = data["labourPaymentStatus"] as? String ?? "unpaid"
                
                // 2. LOGIC: If labour is not paid, employee gets 0 for this specific job in the report
                let actualEmpProfForReport = (labStatus.lowercased() == "paid") ? rawEmpProf : 0.0
                
                // 3. Accumulate totals using the conditional value
                totalEmpProfit += actualEmpProfForReport
                totalShopProfit += shopProf
                
                // 4. Return the Job object
                // Note: We keep the original employeeProfit in the struct so the
                // Detail view can still show what they *will* earn once paid.
                return RepairJob(
                    id: doc.documentID,
                    customerName: data["customerName"] as? String ?? "",
                    deviceName: data["deviceModel"] as? String ?? "",
                    repairedBy: data["technicianName"] as? String ?? "",
                    technicianId: data["technicianId"] as? String ?? "",
                    partName: data["partUsed"] as? String ?? "",
                    labourCost: data["labourCost"] as? Double ?? 0.0,
                    partsCost: data["partsCost"] as? Double ?? 0.0,
                    buyingCost: data["buyingCost"] as? Double ?? 0.0,
                    totalBill: data["totalBill"] as? Double ?? 0.0,
                    employeeProfit: actualEmpProfForReport, // Show 0 in table if unpaid
                    totalProfitCost: shopProf,
                    status: data["status"] as? String ?? "",
                    date: (data["date"] as? Timestamp)?.dateValue() ?? Date(),
                    shareType: data["shareType"] as? String ?? "",
                    isManualPart: data["isManualPart"] as? Bool ?? false,
                    labourPaymentStatus: labStatus,
                    productPaymentStatus: data["productPaymentStatus"] as? String ?? "",
                    shopName: data["shopName"] as? String ?? "NA",
                    originalShareValue:   data["originalShareValue"] as? Double ?? 0.0
                    
                )
            }

            self.updateUI(totalEmp: totalEmpProfit, totalShop: totalShopProfit)
        }
    }

    // Clean helper for UI updates
    func updateUI(totalEmp: Double, totalShop: Double) {
        DispatchQueue.main.async {
            self.employeeProfit.text = String(format: "PKR %.2f", totalEmp)
            self.ShopeProfit.text = String(format: "PKR %.2f", totalShop)
            self.tableView.reloadData()
            self.nodataImage.isHidden = !self.filteredJobs.isEmpty
        }
    }

    // MARK: - TableView Logic
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredJobs.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! ReportsTableViewCell
        let job = filteredJobs[indexPath.row]
        
        cell.repairNamelb.text = job.repairedBy
        cell.customerName.text = "Customer Name: \(job.customerName)"
        
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        cell.datelb.text = formatter.string(from: job.date)
        
        cell.amountlb.text = "PKR \(job.totalBill)"
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        126
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let job = filteredJobs[indexPath.row]
        
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let loginVC = storyBoard.instantiateViewController(withIdentifier: "DetailReportViewController") as! DetailReportViewController
        loginVC.job = job
        loginVC.modalPresentationStyle = .fullScreen
        loginVC.modalTransitionStyle = .crossDissolve
        self.present(loginVC, animated: true, completion: nil)
    }
    
    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
