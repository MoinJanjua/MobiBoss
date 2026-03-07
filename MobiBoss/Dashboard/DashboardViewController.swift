//
//  DashboardViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 03/02/2026.
//

import UIKit
import FirebaseAuth
import FirebaseFirestore

class DashboardViewController: UIViewController {

    @IBOutlet weak var bgView: UIView!
    @IBOutlet weak var collectionview: UICollectionView!
    @IBOutlet weak var morninglb: UILabel!
    @IBOutlet weak var dateTimelb: UILabel!
    @IBOutlet weak var todaySales: UILabel!
    
    
    let db = Firestore.firestore()
    
    let items: [(title: String, image: String)] = [
            ("Employees", "employees"),
            ("Shops", "shop"),
            ("Parts & Inventory", "jobs"),
            ("Sales & Repairig", "inventory"),
            ("Reports", "reports"),
            ("Settings", "Settings"),
            ("Log Out", "logout")
        ]
    override func viewDidLoad() {
        super.viewDidLoad()

       // applyGradientToView(view: bgView)
        collectionview.dataSource = self
        collectionview.delegate = self
        collectionview.collectionViewLayout = UICollectionViewFlowLayout()
        setCurrentDate()
        fetchUserData()
        addDropShadowWhite(to: bgView)
        fetchTodaySales()
       
    }
    
    
    func fetchTodaySales() {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        
        let calendar = Calendar.current
        let now = Date()
        
        // Exact range for Today
        let startOfToday = calendar.startOfDay(for: now)
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: startOfToday)!
        
        let startTimestamp = Timestamp(date: startOfToday)
        let endTimestamp = Timestamp(date: endOfToday)
        
        db.collection("RepairJobs")
            .whereField("owner_id", isEqualTo: ownerID)
            .whereField("date", isGreaterThanOrEqualTo: startTimestamp)
            .whereField("date", isLessThan: endTimestamp)
            .addSnapshotListener { (snapshot, error) in
                if let err = error {
                    print("Error: \(err.localizedDescription)")
                    return
                }
                
                var dailyShopEarnings = 0.0
                
                snapshot?.documents.forEach { doc in
                    let data = doc.data()
                    
                    // This field now contains (Labour - Employee Share) + (Part Selling - Part Buying)
                    let shopNet = data["totalProfitCost"] as? Double ?? 0.0
                    
                    // Check if the job wasn't returned
                    let status = data["status"] as? String ?? ""
                    if status != "RETURN" {
                        dailyShopEarnings += shopNet
                    }
                }
                
                DispatchQueue.main.async {
                    // Displaying only the Shop's actual earnings
                    self.todaySales.text = String(format: "PKR %.0f", dailyShopEarnings)
                }
            }
    }
    
    func setCurrentDate() {
            let formatter = DateFormatter()
            // "EEE" for Tue, "d" for 1, "MMM" for Feb, "yyyy" for 2026
            formatter.dateFormat = "EEE,  d  MMM  yyyy"
            let dateString = formatter.string(from: Date())
            
            DispatchQueue.main.async {
                self.dateTimelb.text = dateString
            }
        }
    
    func fetchUserData() {
            guard let userId = Auth.auth().currentUser?.uid else { return }

            db.collection("Users").document(userId).getDocument { (document, error) in
                if let document = document, document.exists {
                    let data = document.data()
                    let name = data?["username"] as? String ?? "Boss"
                    
                    // Combine Greeting + Name
                    let greeting = self.getGreeting()
                    
                    // Update UI on the main thread
                    DispatchQueue.main.async {
                        self.morninglb.text = "\(greeting),  \(name)!"
                    }
                } else {
                    print("Document does not exist")
                    self.morninglb.text = "\(self.getGreeting()), Boss!"
                }
            }
        }
    
    func getGreeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        
        switch hour {
        case 5..<12:
            return "Good Morning"
        case 12..<17:
            return "Good Afternoon"
        case 17..<21:
            return "Good Evening"
        default:
            return "Good Night"
        }
    }


}


extension DashboardViewController: UICollectionViewDataSource {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return items.count
    }
    
    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath)
    -> UICollectionViewCell {
        
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath) as! DashboardCollectionViewCell
        
        let item = items[indexPath.row]
        
        cell.titleLabel.text =  item.title
        cell.iconImageView.image = UIImage(named: item.image)
        
        
        return cell
    }
}

// MARK: - CollectionView Delegate
extension DashboardViewController: UICollectionViewDelegate {
    
    func collectionView(_ collectionView: UICollectionView,
                        didSelectItemAt indexPath: IndexPath) {
        
        
        if indexPath.row == 0
        {
            
            let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
            let newViewController = storyBoard.instantiateViewController(withIdentifier: "EmployeesViewController") as! EmployeesViewController
            newViewController.modalPresentationStyle = UIModalPresentationStyle.fullScreen
            newViewController.modalTransitionStyle = .crossDissolve
            self.present(newViewController, animated: true, completion: nil)
        }
        
        
        if indexPath.row == 1
        {
            
            let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
            let newViewController = storyBoard.instantiateViewController(withIdentifier: "ShopListViewController") as! ShopListViewController
            newViewController.modalPresentationStyle = UIModalPresentationStyle.fullScreen
            newViewController.modalTransitionStyle = .crossDissolve
            self.present(newViewController, animated: true, completion: nil)
        }
       
        
        if indexPath.row == 2
        {
            
            let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
            let newViewController = storyBoard.instantiateViewController(withIdentifier: "PartListViewController") as! PartListViewController
            newViewController.modalPresentationStyle = UIModalPresentationStyle.fullScreen
            newViewController.modalTransitionStyle = .crossDissolve
            self.present(newViewController, animated: true, completion: nil)
        }
       
        if indexPath.row == 3
        {
            
            let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
            let newViewController = storyBoard.instantiateViewController(withIdentifier: "RepairJobViewController") as! RepairJobViewController
            newViewController.modalPresentationStyle = UIModalPresentationStyle.fullScreen
            newViewController.modalTransitionStyle = .crossDissolve
            self.present(newViewController, animated: true, completion: nil)
        }
        
        if indexPath.row == 4
        {
            let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
            let newViewController = storyBoard.instantiateViewController(withIdentifier: "ReportsViewController") as! ReportsViewController
            newViewController.modalPresentationStyle = UIModalPresentationStyle.fullScreen
            newViewController.modalTransitionStyle = .crossDissolve
            self.present(newViewController, animated: true, completion: nil)
       
        }
        
        if indexPath.row == 5
        {
            
            let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
            let newViewController = storyBoard.instantiateViewController(withIdentifier: "SettingsViewController") as! SettingsViewController
            newViewController.modalPresentationStyle = UIModalPresentationStyle.fullScreen
            newViewController.modalTransitionStyle = .crossDissolve
            self.present(newViewController, animated: true, completion: nil)
        }

        if indexPath.row == 6
        {
            let alert = UIAlertController(title: "Logout", message: "Are you sure you want to sign out?", preferredStyle: .alert)
            
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
            
            alert.addAction(UIAlertAction(title: "Logout", style: .destructive, handler: { _ in
                do {
                    // 1. Tell Firebase to sign out
                    try Auth.auth().signOut()
                    
                    // 2. Navigate back to Login Screen
                    // Note: Replace "LoginViewController" with the actual ID of your login screen in Storyboard
                    let storyboard = UIStoryboard(name: "Main", bundle: nil)
                    let loginVC = storyboard.instantiateViewController(withIdentifier: "LoginViewController")
                    
                    // This makes the login screen the new root so the user can't "swipe back" into the app
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let window = windowScene.windows.first {
                        window.rootViewController = loginVC
                        window.makeKeyAndVisible()
                        
                        // Optional: Add a smooth transition
                        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: nil, completion: nil)
                    }
                    
                } catch let error as NSError {
                    print("Error signing out: %@", error.localizedDescription)
                }
            }))
            
            self.present(alert, animated: true, completion: nil)
        }
        
    }
}

// MARK: - Layout
extension DashboardViewController: UICollectionViewDelegateFlowLayout {
    
  
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let collectionViewWidth = collectionView.bounds.width
        let spacing: CGFloat = 10
        let availableWidth = collectionViewWidth - (spacing * 3)
        let width = availableWidth / 2
        return CGSize(width: width + 3, height: width + 14)
        // return CGSize(width: wallpaperCollectionView.frame.size.width , height: wallpaperCollectionView.frame.size.height)
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        return 10 // Adjust as needed
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, insetForSectionAt section: Int) -> UIEdgeInsets {
        return UIEdgeInsets(top: 20, left: 5, bottom: 20, right: 5) // Adjust as needed
    }
}
