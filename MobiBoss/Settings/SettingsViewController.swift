//
//  SettingsViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 13/02/2026.


import UIKit
import FirebaseAuth
import FirebaseFirestore

class SettingsViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate, UITextFieldDelegate {
    
    @IBOutlet weak var SettingTB: UITableView!
    @IBOutlet weak var vesion_Label: UILabel!
    
    var settingList = [String]()
    var settingImgs = ["3d", "3d", "3d", "3d", "3d", "3d", "3d"] // Kept matched to 7 items
    let db = Firestore.firestore()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        settingList = [
            "Welcome",
            "About Us",
            "Feedback/Complaints",
            "Share App",
            "Clear History / Custom Range", // Index 4
            "Log Out",                      // Index 5
            "Delete Account Permanently"     // Index 6
        ]
        
        SettingTB.delegate = self
        SettingTB.dataSource = self
        
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] ?? "N/A"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] ?? "N/A"
        vesion_Label.text = "Version \(version) (\(build))"
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    func makeImageViewCircular(imageView: UIImageView) {
        imageView.layer.cornerRadius = imageView.frame.size.width / 2
        imageView.clipsToBounds = true
    }
    
    private func navigateToGateway() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        // CRITICAL: Replace "LoginViewController" with your exact Entry/Login storyboard ID
        let loginVC = storyboard.instantiateViewController(withIdentifier: "LoginViewController")
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            window.rootViewController = loginVC
            window.makeKeyAndVisible()
            UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: nil, completion: nil)
        }
    }
    
    // MARK: - Core Account Deletion Logic
    private func executePermanentAccountDeletion() {
        guard let user = Auth.auth().currentUser else { return }
        let userId = user.uid
        
        // Show an alert activity indicator style message
        let loadingAlert = UIAlertController(title: "Deleting Data", message: "Please wait while we purge your records from our systems...", preferredStyle: .alert)
        self.present(loadingAlert, animated: true)
        
        let batch = db.batch()
        
        // 1. Wipe everything associated with this owner from the RepairJobs collection
        db.collection("RepairJobs").whereField("owner_id", isEqualTo: userId).getDocuments { [weak self] (repairSnapshot, _) in
            if let repairDocs = repairSnapshot?.documents {
                for doc in repairDocs {
                    batch.deleteDocument(doc.reference)
                }
            }
            
            // 2. Wipe everything associated with this owner from the EmployeePayments collection
            self?.db.collection("EmployeePayments").whereField("owner_id", isEqualTo: userId).getDocuments { (paymentSnapshot, _) in
                if let paymentDocs = paymentSnapshot?.documents {
                    for doc in paymentDocs {
                        batch.deleteDocument(doc.reference)
                    }
                }
                
                // Commit data deletions
                batch.commit { error in
                    // 3. Delete the actual user security authentication block
                    user.delete { authError in
                        DispatchQueue.main.async {
                            loadingAlert.dismiss(animated: true) {
                                if let error = authError {
                                    // Security fallback if authentication session token has expired
                                    let errorAlert = UIAlertController(
                                        title: "Security Timeout",
                                        message: "For security, data cleanup actions require a fresh sign-in. Please log out, sign right back into your profile, and tap delete again.",
                                        preferredStyle: .alert
                                    )
                                    errorAlert.addAction(UIAlertAction(title: "OK", style: .default))
                                    self?.present(errorAlert, animated: true)
                                    print("Auth error profile delete context: \(error.localizedDescription)")
                                } else {
                                    self?.navigateToGateway()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    @IBAction func backButton(_ sender: Any) {
        self.dismiss(animated: true)
    }
}

extension SettingsViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return settingList.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "settingCell", for: indexPath) as! SideMenuTableViewCell
        
        cell.sMenuImgs?.image = UIImage(named: settingImgs[indexPath.row])
        cell.sidemenu_label.text = settingList[indexPath.row]
        
        // Highlight Apple compliance deletion option clearly in red text
        if indexPath.row == 6 {
            cell.sidemenu_label.textColor = .systemRed
        } else {
            cell.sidemenu_label.textColor = .white
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 80
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        
        switch indexPath.row {
        case 0:
            let vc = storyBoard.instantiateViewController(withIdentifier: "WelcomeViewController") as! WelcomeViewController
            vc.modalPresentationStyle = .fullScreen
            vc.modalTransitionStyle = .crossDissolve
            self.present(vc, animated: true)
            
        case 1:
            let vc = storyBoard.instantiateViewController(withIdentifier: "AboutUSViewController") as! AboutUSViewController
            vc.modalPresentationStyle = .fullScreen
            vc.modalTransitionStyle = .crossDissolve
            self.present(vc, animated: true)
            
        case 2:
            let vc = storyBoard.instantiateViewController(withIdentifier: "FeedbackViewController") as! FeedbackViewController
            vc.modalPresentationStyle = .fullScreen
            vc.modalTransitionStyle = .crossDissolve
            self.present(vc, animated: true)
            
        case 3:
            let appURL = "https://apps.apple.com/app/id45434342" // Replace with actual Apple ID later
            let shareText = "Check out this amazing app: MosamPOS! Download here: \(appURL)"
            let activityVC = UIActivityViewController(activityItems: [shareText], applicationActivities: nil)
            self.present(activityVC, animated: true)
            
        case 4: // Clear History / Custom Range
            let vc = storyBoard.instantiateViewController(withIdentifier: "CustomRangeViewController") as! CustomRangeViewController
            vc.modalPresentationStyle = .fullScreen
            vc.modalTransitionStyle = .crossDissolve
            self.present(vc, animated: true)
            
        case 5: // Log Out
            let alert = UIAlertController(title: "Logout", message: "Are you sure you want to sign out?", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            alert.addAction(UIAlertAction(title: "Logout", style: .destructive, handler: { [weak self] _ in
                do {
                    try Auth.auth().signOut()
                    self?.navigateToGateway()
                } catch {
                    print("Error signing out: \(error.localizedDescription)")
                }
            }))
            self.present(alert, animated: true)
            
        case 6: // Delete Account Permanently (Apple Mandated Action)
            let alert = UIAlertController(
                title: "Delete Account Permanently?",
                message: "This step will entirely wipe out your user login identity, associated mobile shop logs, technician sheets, and payment values. This cannot be reversed.",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            alert.addAction(UIAlertAction(title: "Delete Permanently", style: .destructive, handler: { [weak self] _ in
                self?.executePermanentAccountDeletion()
            }))
            self.present(alert, animated: true)
            
        default:
            break
        }
    }
}
