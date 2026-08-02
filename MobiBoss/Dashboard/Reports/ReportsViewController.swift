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
    @IBOutlet weak var payLumsumbtnHeight: NSLayoutConstraint!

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
        payLumsumbtnHeight.constant = 0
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
        guard let ownerID = Auth.auth().currentUser?.uid else {
            print("DEBUG: No User ID found yet")
            return
        }
        
        // Use addSnapshotListener instead of getDocuments
        db.collection("Employees")
            .whereField("owner_id", isEqualTo: ownerID)
            .addSnapshotListener { [weak self] (snapshot, error) in
                guard let self = self else { return }
                
                if let err = error {
                    print("DEBUG: Error fetching employees: \(err.localizedDescription)")
                    return
                }
                
                guard let docs = snapshot?.documents else { return }
                
                // Map documents to Employee objects
                self.employeesList = docs.compactMap { doc -> Employee? in
                    let data = doc.data()
                    return Employee(id: doc.documentID,
                                    name: data["name"] as? String ?? "",
                                    category: "",
                                    shareValue: "",
                                    contact: "",
                                    joinDate: Date())
                }
                
                // Update DropDown on main thread
                DispatchQueue.main.async {
                    var names = ["All"]
                    names.append(contentsOf: self.employeesList.map { $0.name })
                    
                    self.SelelctEmployeeDD.optionArray = names
                    
                    // Set the selection logic ONCE
                    self.SelelctEmployeeDD.didSelect { [weak self] (name, index, id) in
                        guard let self = self else { return }
                        self.SelelctEmployeeDD.text = name
                        
                        if name == "All" {
                            self.selectedTechnicianId = "all"
                            self.payLumsumbtnHeight.constant = 0
                        } else {
                            // Check bounds to prevent crash if list changed
                            if index > 0 && (index - 1) < self.employeesList.count {
                                self.selectedTechnicianId = self.employeesList[index - 1].id
                                self.payLumsumbtnHeight.constant = 35
                            }
                        }
                        self.fetchReportData()
                    }
                    
                    print("DEBUG: Successfully fetched \(self.employeesList.count) employees")
                }
            }
    }
    
    
    func fetchReportData() {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        
        let selectedName = SelelctEmployeeDD.text ?? ""
        if selectedName.isEmpty { return }

        // Use start and end of day for precise filtering
        let startTimestamp = Timestamp(date: Calendar.current.startOfDay(for: fromDatePicker.date))
        let endDay = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: toDatePicker.date))!
        let endTimestamp = Timestamp(date: endDay)

        var query = db.collection("RepairJobs")
            .whereField("owner_id", isEqualTo: ownerID)
            .whereField("date", isGreaterThanOrEqualTo: startTimestamp)
            .whereField("date", isLessThan: endTimestamp)
        
        // --- CONDITIONAL FILTER ---
        if selectedName != "All" {
            query = query.whereField("technicianName", isEqualTo: selectedName)
        }

        query.getDocuments { (snapshot, error) in
            if let err = error {
                print("Error: \(err.localizedDescription)")
                return
            }

            var totalEmpProfit = 0.0
            var totalShopProfit = 0.0

            guard let documents = snapshot?.documents, !documents.isEmpty else {
                self.filteredJobs = []
                self.updateUI(totalEmp: 0, totalShop: 0)
                return
            }

            self.filteredJobs = documents.compactMap { doc -> RepairJob? in
                let data = doc.data()
                
                let rawEmpProf = data["employeeProfit"] as? Double ?? 0.0
                let shopProf = data["totalProfitCost"] as? Double ?? 0.0
                let labStatus = data["labourPaymentStatus"] as? String ?? "unpaid"
                
                // Logic: Profit only counts toward "Total Earned" if it's marked as paid
                let actualEmpProfForReport = (labStatus.lowercased() == "paid") ? rawEmpProf : 0.0
                
                totalEmpProfit += actualEmpProfForReport
                totalShopProfit += shopProf
                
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
                    employeeProfit: actualEmpProfForReport,
                    totalProfitCost: shopProf,
                    status: data["status"] as? String ?? "",
                    date: (data["date"] as? Timestamp)?.dateValue() ?? Date(),
                    shareType: data["shareType"] as? String ?? "",
                    isManualPart: data["isManualPart"] as? Bool ?? false,
                    labourPaymentStatus: labStatus,
                    productPaymentStatus: data["productPaymentStatus"] as? String ?? "",
                    shopName: data["shopName"] as? String ?? "NA",
                    originalShareValue: data["originalShareValue"] as? Double ?? 0.0
                )
            }

            // Sort by date (newest first)
            self.filteredJobs.sort { $0.date > $1.date }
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
        
        cell.devcieNmaelb.text =  "Device/Modal Name: \(job.deviceName)"
        cell.partNameName.text = "Part Name: \(job.partName)"
        
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        cell.datelb.text = formatter.string(from: job.date)
        
        cell.amountlb.text = "TotalAmount: PKR \(job.totalBill)"
        cell.Owneramountlb.text = "Owner Profit: PKR \(job.totalProfitCost)"
        cell.employeeamountlb.text = "\(job.repairedBy)'s Profit: PKR \(job.employeeProfit)"
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        167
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
    
    @IBAction func PaylumSumbtntapped(_ sender: Any) {
        // 1. Validation: Ensure a specific employee is selected
        guard !selectedTechnicianId.isEmpty, selectedTechnicianId != "all" else {
            let alert = UIAlertController(title: "Selection Required", message: "Please select a specific employee to process a payment.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }

        // 2. Find the full Employee object from your list
        guard let employeeToPay = employeesList.first(where: { $0.id == selectedTechnicianId }) else { return }

        // 3. Navigate to EmployeesDetailsViewController
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        if let payVC = storyBoard.instantiateViewController(withIdentifier: "EmployeesDetailsViewController") as? EmployeesDetailsViewController {
            
            // Pass the employee object
            payVC.selectedEmployee = employeeToPay
            
            payVC.modalTransitionStyle = .crossDissolve
            payVC.modalPresentationStyle = .fullScreen
            
            self.present(payVC, animated: true) {
                // Optional: Automatically open the pay view when the screen appears
                payVC.payViewBtnTapped(self)
            }
        }
    }}


