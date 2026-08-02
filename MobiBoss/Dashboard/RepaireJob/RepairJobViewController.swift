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
    var repairJobs: [RepairJob] = []           // Everything fetched from Firestore (all statuses)
    var filteredJobs: [RepairJob] = []         // What the table actually shows (after the tab/status filter)
    var jobListener: ListenerRegistration?
    
    // Date Pickers
    let fromDatePicker = UIDatePicker()
    let toDatePicker = UIDatePicker()
    
    // Employee Dropdown Data
    let empDropDown = DropDown()
    var employees: [String] = ["All Employees"] // Default option
    var selectedEmployee: String = "All Employees"
    
    
    var lastDocument: DocumentSnapshot? = nil
    var isFetching = false
    var hasMoreData = true
    let pageSize = 100

    // Controls whether the list should re-fetch when the screen reappears.
    // true on first load, and set true again only after a create/update/delete.
    // Just viewing a record's details leaves it false, so the existing list is kept.
    var needsRefresh = true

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
        setupEmployeeDropDown()
        fetchEmployees()
        
      
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        // Only re-fetch when something actually changed (first load, or after a
        // create/update/delete). Returning from a details-only view keeps the
        // current list exactly as it was.
        if needsRefresh {
            needsRefresh = false
            startListeningForJobs()
        }
    }
   
    
    @objc func segmentChanged() {
        // Tab/status filtering is done client-side, so no need to re-download.
        // Just re-filter the data we already have (and keep loading if the
        // selected tab shows only a few rows but more data still exists).
        applyFilterAndReload()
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
        resetAndFetch()
    }

    private func resetAndFetch() {
        repairJobs.removeAll()
        filteredJobs.removeAll()
        lastDocument = nil
        hasMoreData = true
        tv.reloadData()
        fetchJobs()
    }

    // Rebuilds `filteredJobs` from `repairJobs` based on the selected tab,
    // reloads the table, and — if the current tab only has a few matching rows
    // but more pages still exist on the server — keeps fetching so that every
    // matching record eventually shows up (not just the ones on page 1).
    private func applyFilterAndReload() {
        switch segmentedCtrl.selectedSegmentIndex {
        case 1:
            filteredJobs = repairJobs.filter { $0.labourPaymentStatus.lowercased() == "paid" }
        case 2:
            filteredJobs = repairJobs.filter { $0.labourPaymentStatus.lowercased() == "unpaid" }
        case 3:
            filteredJobs = repairJobs.filter { $0.labourPaymentStatus.lowercased() == "deliverpaid" }
        default:
            // "All" tab – show everything, no filter.
            filteredJobs = repairJobs
        }

        nodataImage.isHidden = !filteredJobs.isEmpty
        tv.reloadData()

        // If this tab has fewer than a full page of matches but there is still
        // more data to load, pull the next page automatically so the user sees
        // all matching records without having to scroll/filter manually.
        if hasMoreData && !isFetching && filteredJobs.count < pageSize {
            fetchJobs()
        }
    }
    
    func fetchJobs() {
        // CRITICAL: Stop if we are already fetching OR if there is no more data to get
        guard !isFetching && hasMoreData else { return }
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        
        isFetching = true

        // 1. Base Query
        var query: Query = db.collection("RepairJobs")
            .whereField("owner_id", isEqualTo: ownerID)
            .order(by: "date", descending: true)

        // 2. Date Filter
        if let fromText = fromTF.text, !fromText.isEmpty,
           let toText = ToTF.text, !toText.isEmpty {
            let calendar = Calendar.current
            let startDate = calendar.startOfDay(for: fromDatePicker.date)
            let endDate = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: toDatePicker.date) ?? toDatePicker.date
            
            query = query.whereField("date", isGreaterThanOrEqualTo: Timestamp(date: startDate))
                         .whereField("date", isLessThanOrEqualTo: Timestamp(date: endDate))
        }
        
        // 3. Apply Filters
        if selectedEmployee != "All Employees" {
            query = query.whereField("technicianName", isEqualTo: selectedEmployee)
        }

        // NOTE: The tab/status (paid / unpaid / delivered) is intentionally NOT
        // filtered here. Doing it server-side alongside `order(by: "date")`
        // requires a Firestore composite index and made the Unpaid/Delivered
        // tabs come back empty when it was missing. Instead we fetch every
        // record and filter by status client-side in `applyFilterAndReload()`,
        // so all tabs reliably show all their records by default.

        // 4. Limit and Pagination Cursor
        query = query.limit(to: pageSize)
        if let lastCursor = lastDocument {
            query = query.start(afterDocument: lastCursor)
        }
        
        // 5. Execute
        query.getDocuments { [weak self] (snapshot, error) in
            guard let self = self else { return }
            
            // Reset fetching flag immediately when data returns
            self.isFetching = false
            
            if let err = error {
                print("Firestore Error: \(err.localizedDescription)")
                return
            }
            
            guard let docs = snapshot?.documents, !docs.isEmpty else {
                self.hasMoreData = false
                return
            }
            
            // Update the cursor to the last item in THIS batch
            self.lastDocument = docs.last
            
            // If we got fewer records than the pageSize, we know there's no more data left
            if docs.count < self.pageSize {
                self.hasMoreData = false
            }

            let newJobs = docs.compactMap { doc -> RepairJob? in
                let data = doc.data()
                let date = (data["date"] as? Timestamp)?.dateValue() ?? Date()
                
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
                    employeeProfit: data["employeeProfit"] as? Double ?? 0.0,
                    totalProfitCost: data["totalProfitCost"] as? Double ?? 0.0,
                    status: data["status"] as? String ?? "Received",
                    date: date,
                    shareType: data["shareType"] as? String ?? "Fixed",
                    isManualPart: data["isManualPart"] as? Bool ?? false,
                    labourPaymentStatus: data["labourPaymentStatus"] as? String ?? "unpaid",
                    productPaymentStatus: data["productPaymentStatus"] as? String ?? "unpaid",
                    shopName: data["shopName"] as? String ?? "NA",
                    originalShareValue: data["originalShareValue"] as? Double ?? 0.0
                )
            }

            // Add to existing list
            self.repairJobs.append(contentsOf: newJobs)

            DispatchQueue.main.async {
                // Re-apply the current tab's status filter over the full data set.
                self.applyFilterAndReload()
            }
        }
    }
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let offsetY = scrollView.contentOffset.y
        let contentHeight = scrollView.contentSize.height
        
        // Only call if we aren't already fetching and have data left
        if offsetY > contentHeight - scrollView.frame.height && !isFetching && hasMoreData {
            fetchJobs()
        }
    }

        // Important: Stop listening when the screen is destroyed to save battery/data
        deinit {
            jobListener?.remove()
        }

    // MARK: - TableView Methods
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredJobs.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! RepaireJobTableViewCell

        let job = filteredJobs[indexPath.row]
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MMM-yyyy hh:mm a"
        
        //cell.customerNamelb.text = "Customer: \(job.customerName)"
       // cell.deviceModellb.text = "Device Name: \(job.deviceName)"
        cell.repaireBylb.text = "Repaire By: \(job.repairedBy)"
        cell.datelb.text = formatter.string(from: job.date)
        cell.productCost.text = "Part Cost:\(job.partsCost)  |"
        cell.labourCostlb.text = "  Labour Cost:\(job.labourCost)"
        cell.statuslb.text = job.labourPaymentStatus
        cell.deviceNamelb.text = "\(job.deviceName)"
        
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
        return 146
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let job = filteredJobs[indexPath.row]
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let detailsVC = storyBoard.instantiateViewController(withIdentifier: "DetailsRepairJobViewController") as! DetailsRepairJobViewController
        detailsVC.repair = job
        // Only flag a refresh if the user actually edits / returns / deletes the
        // job inside the details screen. Simply viewing it won't refresh the list.
        detailsVC.onDataChanged = { [weak self] in
            self?.needsRefresh = true
        }
        detailsVC.modalPresentationStyle = .fullScreen
        detailsVC.modalTransitionStyle = .crossDissolve
        present(detailsVC, animated: true, completion: nil)
    }

    @IBAction func addbtntapped(_ sender: Any) {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let addVC = storyBoard.instantiateViewController(withIdentifier: "AddRepairJobViewController") as! AddRepairJobViewController
        // Refresh the list only when a new job is actually saved.
        addVC.onDataChanged = { [weak self] in
            self?.needsRefresh = true
        }
        addVC.modalPresentationStyle = .fullScreen
        self.present(addVC, animated: true)
    }
    
    @IBAction func resetdateFilter(_ sender: Any) {
        fromTF.text = ""
        ToTF.text = ""
        segmentedCtrl.selectedSegmentIndex = 0
        selectedEmployee = "All Employees"
        employeeDD.text = "All Employees"
        
        resetAndFetch()
    }
    
    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
