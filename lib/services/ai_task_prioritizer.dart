
import 'package:cloud_firestore/cloud_firestore.dart';

class AITaskPrioritizer {
  static List<QueryDocumentSnapshot> prioritizeTasks(
      List<QueryDocumentSnapshot> tasks) {
    List<QueryDocumentSnapshot> prioritizedTasks = [];
    List<QueryDocumentSnapshot> normalTasks = [];
    List<QueryDocumentSnapshot> doneTasks = [];

    for (var task in tasks) {
      var data = task.data() as Map<String, dynamic>;

      String status = (data['status'] ?? '').toString().toLowerCase();
      if (status == 'done') {
        doneTasks.add(task);
        continue;
      }

      String priority = (data['priority'] ?? 'medium').toLowerCase();
      DateTime? dueDate;
      try {
        dueDate = (data['dueDate'] as Timestamp).toDate();
      } catch (_) {
        normalTasks.add(task);
        continue;
      }

      int daysLeft = dueDate.difference(DateTime.now()).inDays;
      int urgencyScore = 0;

      // ✅ Priority-based base scores
      if (priority == 'urgent') {
        urgencyScore += 5; // highest priority
      } else if (priority == 'high') {
        urgencyScore += 3;
      } else if (priority == 'medium') {
        urgencyScore += 2;
      } else if (priority == 'low') {
        urgencyScore += 1;
      }

      // ✅ Add extra urgency based on due date
      if (daysLeft <= 0) {
        urgencyScore += 3;
      } else if (daysLeft == 1) {
        urgencyScore += 2;
      } else if (daysLeft <= 3) {
        urgencyScore += 1;
      }

      // ✅ Urgent + High urgency → prioritized list
      if (urgencyScore >= 4) {
        prioritizedTasks.add(task);
      } else {
        normalTasks.add(task);
      }
    }

    // ✅ Sort prioritized tasks by urgency and due date
    prioritizedTasks.sort((a, b) {
      var aData = a.data() as Map<String, dynamic>;
      var bData = b.data() as Map<String, dynamic>;

      DateTime aDue = (aData['dueDate'] as Timestamp).toDate();
      DateTime bDue = (bData['dueDate'] as Timestamp).toDate();

      String aPriority = (aData['priority'] ?? 'medium').toLowerCase();
      String bPriority = (bData['priority'] ?? 'medium').toLowerCase();

      int aScore = _priorityValue(aPriority);
      int bScore = _priorityValue(bPriority);

      // ✅ Higher priority first, earlier due date next
      if (aScore != bScore) {
        return bScore - aScore;
      } else {
        return aDue.compareTo(bDue);
      }
    });

    return [...prioritizedTasks, ...normalTasks, ...doneTasks];
  }

  static bool isTaskAIPrioritized(QueryDocumentSnapshot task) {
    var data = task.data() as Map<String, dynamic>;

    String status = (data['status'] ?? '').toString().toLowerCase();
    if (status == 'done') return false;

    String priority = (data['priority'] ?? 'medium').toLowerCase();
    DateTime? dueDate;
    try {
      dueDate = (data['dueDate'] as Timestamp).toDate();
    } catch (_) {
      return false;
    }

    int daysLeft = dueDate.difference(DateTime.now()).inDays;
    int urgencyScore = 0;

    if (priority == 'urgent') {
      urgencyScore += 5;
    } else if (priority == 'high') {
      urgencyScore += 3;
    } else if (priority == 'medium') {
      urgencyScore += 2;
    } else if (priority == 'low') {
      urgencyScore += 1;
    }

    if (daysLeft <= 0) {
      urgencyScore += 3;
    } else if (daysLeft == 1) {
      urgencyScore += 2;
    } else if (daysLeft <= 3) {
      urgencyScore += 1;
    }

    return urgencyScore >= 4;
  }

  // ✅ Updated to include 'urgent'
  static int _priorityValue(String priority) {
    switch (priority) {
      case 'urgent':
        return 4;
      case 'high':
        return 3;
      case 'medium':
        return 2;
      case 'low':
      default:
        return 1;
    }
  }
}

 