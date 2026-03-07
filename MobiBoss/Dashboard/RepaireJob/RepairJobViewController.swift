//
//  RepairJobViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 05/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth

class RepairJobViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    @IBOutlet weak var tv: UITableView!
    @IBOutlet weak var addbtn: UIButton!
    @IBOutlet weak var nodataImage: UIImageView!
    @IBOutlet weak var segmentedCtrl: UISegmentedControl!
    @IBOutlet weak var fromTF: UITextField!
    @IBOutlet weak var ToTF: UITextField!
    @IBOutlet weak var employeeDD: DropDown!
    
    // MARK: - Variables
    let db = Firestore.firestore()
    var repairJobs: [RepairJob] = []
    var jobListener: ListenerRegistration?
    
    // Date Pickers
    let fromDatePicker = UIDatePicker()
    let toDatePicker = UIDatePicker()
    
    // Employee Dropdown Data
    let empDropDown = DropDown()
    var employees: [String] = ["All Employees"] // Default option
    var selectedEmployee: String = "All Employees"

    override func viewDidLoad() {
        super.viewDidLoad()
        tv.delegate = self
        tv.dataSource = self
        self.nodataImage.isHidden = true
        
        if let btn = addbtn {
            roundCorner(button: btn)
        }
        segmentedCtrl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        setupDatePickers()
        setDefaultDates()
        setupEmployeeDropDown()
        fetchEmployees() // Fetch list of technicians from DB
        
        // Start listening with default date range
        startListeningForJobs()
    }
    
    
    @objc func segmentChanged() {
        startListeningForJobs()
    }

    // MARK: - Date Setup
    private func setupDatePickers() {
        fromDatePicker.datePickerMode = .date
        toDatePicker.datePickerMode = .date
        if #available(iOS 14.0, *) {
            fromDatePicker.preferredDatePickerStyle = .wheels
            toDatePicker.preferredDatePickerStyle = .wheels
        }

        fromTF.inputView = fromDatePicker
        ToTF.inputView = toDatePicker

        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let doneBtn = UIBarButtonItem(title: "Done", style: .plain, target: self, action: #selector(donePicker))
        toolbar.setItems([doneBtn], animated: true)
        
        fromTF.inputAccessoryView = toolbar
        ToTF.inputAccessoryView = toolbar
    }

    @objc func donePicker() {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        
        fromTF.text = formatter.string(from: fromDatePicker.date)
        ToTF.text = formatter.string(from: toDatePicker.date)
        
        self.view.endEditing(true)
        startListeningForJobs() // Re-fetch with new dates
    }

    private func setDefaultDates() {
        let calendar = Calendar.current
        let now = Date()
        
        // 1. Set From Date to 1st of current month
        let components = calendar.dateComponents([.year, .month], from: now)
        if let firstDay = calendar.date(from: components) {
            fromDatePicker.date = firstDay
            let formatter = DateFormatter()
            formatter.dateFormat = "dd-MM-yyyy"
            fromTF.text = formatter.string(from: firstDay)
        }
        
        // 2. Set To Date to Today
        toDatePicker.date = now
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        ToTF.text = formatter.string(from: now)
    }

    // MARK: - Dropdown Setup
    private func setupEmployeeDropDown() {
        // 1. Set the initial placeholder/text
        employeeDD.placeholder = "Select Employee"
        employeeDD.text = "All Employees"
        
        // 2. Set the data (Initially just the default)
        employeeDD.optionArray = self.employees
        
        // 3. Handle selection
        employeeDD.didSelect { [weak self] (selectedText, index, id) in
            guard let self = self else { return }
            
            print("Selected Employee: \(selectedText)")
            self.selectedEmployee = selectedText
            
            // 4. Trigger the Firestore refresh
            self.startListeningForJobs()
        }
    }
    

    private func fetchEmployees() {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        
        db.collection("Employees")
            .whereField("owner_id", isEqualTo: ownerID)
            .getDocuments { [weak self] (snapshot, error) in
                guard let self = self else { return }
                
                if let docs = snapshot?.documents {
                    let names = docs.compactMap { $0.data()["name"] as? String }
                    
                    // Update the array and the dropdown UI
                    self.employees = ["All Employees"] + names
                    self.employeeDD.optionArray = self.employees
                }
        }
    }
    
    
    func startListeningForJobs() {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        jobListener?.remove()

        let calendar = Calendar.current
        let startDate = calendar.startOfDay(for: fromDatePicker.date)
        let endDate = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: toDatePicker.date) ?? toDatePicker.date

        // 1. Start with Base Query (Owner + Dates)
        var query: Query = db.collection("RepairJobs")
            .whereField("owner_id", isEqualTo: ownerID)
            .whereField("date", isGreaterThanOrEqualTo: Timestamp(date: startDate))
            .whereField("date", isLessThanOrEqualTo: Timestamp(date: endDate))

        // 2. Apply Employee Filter
        if selectedEmployee != "All Employees" {
            query = query.whereField("technicianName", isEqualTo: selectedEmployee)
        }

        // 3. Apply Status Filter from Segmented Control
        // Index 0 = All, 1 = Paid, 2 = Unpaid, 3 = Delivered
        switch segmentedCtrl.selectedSegmentIndex {
        case 1:
            query = query.whereField("labourPaymentStatus", isEqualTo: "paid")
        case 2:
            query = query.whereField("labourPaymentStatus", isEqualTo: "unpaid")
        case 3:
            query = query.whereField("labourPaymentStatus", isEqualTo: "deliverpaid")
        default:
            break // "All" - no extra filter needed
        }

        // 4. Execute Listener
        jobListener = query.addSnapshotListener { [weak self] (snapshot, error) in
            guard let self = self else { return }
            
            if let err = error {
                print("Firestore Error: \(err.localizedDescription)")
                // NOTE: If you get an error here, check the console for a link to create an INDEX
                return
            }

            self.repairJobs = snapshot?.documents.compactMap { doc -> RepairJob? in
                let data = doc.data()
                let id = doc.documentID
                
                // --- Use your existing mapping logic here ---
                let customerName = data["customerName"] as? String ?? ""
                let technicianName = data["technicianName"] as? String ?? ""
                let labStatus = data["labourPaymentStatus"] as? String ?? "unpaid"
                let date = (data["date"] as? Timestamp)?.dateValue() ?? Date()
                let partsCost = data["partsCost"] as? Double ?? 0.0
                let labourCost = data["labourCost"] as? Double ?? 0.0
                
                return RepairJob(
                    id: id,
                    customerName: customerName,
                    deviceName: data["deviceModel"] as? String ?? "",
                    repairedBy: technicianName,
                    technicianId: data["technicianId"] as? String ?? "",
                    partName: data["partUsed"] as? String ?? "",
                    labourCost: labourCost,
                    partsCost: partsCost,
                    buyingCost: data["buyingCost"] as? Double ?? 0.0,
                    totalBill: data["totalBill"] as? Double ?? 0.0,
                    employeeProfit: data["employeeProfit"] as? Double ?? 0.0,
                    totalProfitCost: data["totalProfitCost"] as? Double ?? 0.0,
                    status: data["status"] as? String ?? "Received",
                    date: date,
                    shareType: data["shareType"] as? String ?? "Fixed",
                    isManualPart: data["isManualPart"] as? Bool ?? false,
                    labourPaymentStatus: labStatus,
                    productPaymentStatus: data["productPaymentStatus"] as? String ?? "unpaid",
                    shopName: data["shopName"] as? String ?? "NA",
                    originalShareValue: data["originalShareValue"] as? Double ?? 0.0
                )
            } ?? []

            self.repairJobs.sort { $0.date > $1.date }

            DispatchQueue.main.async {
                self.nodataImage.isHidden = !self.repairJobs.isEmpty
                self.tv.reloadData()
            }
        }
    }

        // Important: Stop listening when the screen is destroyed to save battery/data
        deinit {
            jobListener?.remove()
        }

    // MARK: - TableView Methods
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return repairJobs.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! RepaireJobTableViewCell
        
        let job = repairJobs[indexPath.row]
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MMM-yyyy hh:mm a"
        
        cell.customerNamelb.text = "Customer Name: \(job.customerName)"
       // cell.deviceModellb.text = "Device Name: \(job.deviceName)"
        cell.repaireBylb.text = "Repaire By: \(job.repairedBy)"
        cell.datelb.text = formatter.string(from: job.date)
        cell.productCost.text = "Part Cost:\(job.partsCost)  |"
        cell.labourCostlb.text = "  Labour Cost:\(job.labourCost)"
        cell.statuslb.text = job.labourPaymentStatus
        
        if  job.labourPaymentStatus == "paid"
        {
            cell.StatusView.backgroundColor = .systemGreen
        }
        else if  job.labourPaymentStatus == "unpaid"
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
        return 145
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let job = repairJobs[indexPath.row]
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let detailsVC = storyBoard.instantiateViewController(withIdentifier: "DetailsRepairJobViewController") as! DetailsRepairJobViewController
        detailsVC.repair = job
        detailsVC.modalPresentationStyle = .fullScreen
        detailsVC.modalTransitionStyle = .crossDissolve
        present(detailsVC, animated: true, completion: nil)
    }

    @IBAction func addbtntapped(_ sender: Any) {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let addVC = storyBoard.instantiateViewController(withIdentifier: "AddRepairJobViewController") as! AddRepairJobViewController
        addVC.modalPresentationStyle = .fullScreen
        self.present(addVC, animated: true)
    }
    
    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
