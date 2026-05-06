//
//  EmployeesViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 03/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth

class EmployeesViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    @IBOutlet weak var tv: UITableView!
    @IBOutlet weak var addbtn: UIButton!
    @IBOutlet weak var nodataImage: UIImageView!
    
    let db = Firestore.firestore()
    var employees: [Employee] = [] // This will now hold real data
    var listener: ListenerRegistration?

    override func viewDidLoad() {
        super.viewDidLoad()
        tv.delegate = self
        tv.dataSource = self
        roundCorner(button: addbtn)
        self.nodataImage.isHidden = true
        // Start listening for data
       
    }
    
    override func viewWillAppear(_ animated: Bool) {
        fetchEmployeesRealtime()
    }

    
    // De-attach listener when leaving the screen to save battery/data
    deinit {
        listener?.remove()
    }

    func fetchEmployeesRealtime() {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }

        listener = db.collection("Employees")
            .whereField("owner_id", isEqualTo: ownerID)
            .addSnapshotListener { (querySnapshot, error) in
                
                if let err = error {
                    print("Error: \(err.localizedDescription)")
                    return
                }

                self.employees.removeAll()

                for document in querySnapshot!.documents {
                    let data = document.data()
                    let id = document.documentID
                    let name = data["name"] as? String ?? ""
                    let category = data["category"] as? String ?? ""
                    let share = data["share_value"] as? String ?? ""
                    let contact = data["contact"] as? String ?? ""
                    let timestamp = data["join_date"] as? Timestamp
                    let dateValue = timestamp?.dateValue() ?? Date()

                    let newEmployee = Employee(id: id, name: name, category: category, shareValue: share, contact: contact, joinDate: dateValue)
                    self.employees.append(newEmployee)
                }

                DispatchQueue.main.async {
                    // LOGIC FIX HERE:
                    // This will hide the image if count > 0, and show it if count == 0
                    self.nodataImage.isHidden = !self.employees.isEmpty
                    self.tv.reloadData()
                }
            }
    }
    // MARK: - TableView Methods
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return employees.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! EmployeesTableViewCell
        let worker = employees[indexPath.row]
        
        // Formatting the date
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM yyyy"
        let dateStr = formatter.string(from: worker.joinDate)
        
        cell.namelb.text = worker.name
        
        // UI Polish: Combining category and value
        let unit = worker.category.contains("Percentage") ? "%" : " PKR"
        cell.employeType.text = "\(worker.category): \(worker.shareValue)\(unit)"
        
        // Displaying Date and Contact
        cell.tasklb.text = "Joined: \(dateStr) | 📞 \(worker.contact)"
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 94
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let worker = employees[indexPath.row]
        
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let newViewController = storyBoard.instantiateViewController(withIdentifier: "EmployeesDetailsViewController") as! EmployeesDetailsViewController
        newViewController.modalPresentationStyle = .fullScreen
        newViewController.modalTransitionStyle = .crossDissolve
        newViewController.selectedEmployee = worker
        self.present(newViewController, animated: true, completion: nil)
    }

    @IBAction func addbtntapped(_ sender: Any) {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let newViewController = storyBoard.instantiateViewController(withIdentifier: "AddEmployeesViewController") as! AddEmployeesViewController
        newViewController.modalPresentationStyle = .fullScreen
        self.present(newViewController, animated: true, completion: nil)
    }
    
    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
