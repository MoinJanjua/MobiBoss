import UIKit
import FirebaseAuth
import CoreNFC

var selectedSTr = String()

class WelcomeViewController: UIViewController {

    @IBOutlet weak var startbtn: UIButton!
  
    
    override func viewDidLoad() {
        super.viewDidLoad()
     
        addDropShadowButtonOne(to: startbtn)
    }

    
    @IBAction func getStartedbtn(_ sender: Any) {

      
        
        if Auth.auth().currentUser != nil {
            let storyBoard = UIStoryboard(name: "Main", bundle: nil)
            let loginVC = storyBoard.instantiateViewController(withIdentifier: "DashboardViewController") as! DashboardViewController
            loginVC.modalPresentationStyle = .fullScreen
            loginVC.modalTransitionStyle = .crossDissolve
            self.present(loginVC, animated: true, completion: nil)
        } else {
            let storyBoard = UIStoryboard(name: "Main", bundle: nil)
            let loginVC = storyBoard.instantiateViewController(withIdentifier: "LoginViewController") as! LoginViewController
            loginVC.modalPresentationStyle = .fullScreen
            loginVC.modalTransitionStyle = .crossDissolve
            self.present(loginVC, animated: true, completion: nil)
        }
        
    }
    
}
