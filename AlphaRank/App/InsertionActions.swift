import Foundation

struct InsertionPreview:Equatable,Sendable {
    let items:[Item]
    let duplicatesSkipped:Int
    let estimatedDuels:Int
}
extension AppStore {
    func previewInsertion(_ list:RankList,items:[Item])->InsertionPreview {
        let capacity=max(0,64-list.items.count)
        var names=Set(list.items.map{ normalizedItemName($0.name).lowercased() })
        var duplicates=0
        var accepted:[Item]=[]
        let seed=list.items.map(\.seed).max() ?? 0
        for item in items {
            var next=item
            next.name=normalizedItemName(item.name)
            guard !next.name.isEmpty else { continue }
            guard names.insert(next.name.lowercased()).inserted else { duplicates+=1;continue }
            guard accepted.count<capacity else { continue }
            next.seed=seed+accepted.count+1
            accepted.append(next)
        }
        let estimate=accepted.indices.reduce(0) { $0+totalRounds(list.order.count+$1+1) }
        return InsertionPreview(items:accepted,duplicatesSkipped:duplicates,estimatedDuels:estimate)
    }
    func beginInsertion(_ id:ID,items:[Item],replaceManualOrder:Bool=false) async->Bool {
        guard let index=data.lists.firstIndex(where:{$0.id==id && $0.status == .done && $0.goal == .full}) else { return false }
        var list=data.lists[index]
        guard list.manualOrder==nil || replaceManualOrder else { return false }
        let preview=previewInsertion(list,items:items)
        let existing=Set(list.items.map(\.id))
        guard !preview.items.isEmpty,Set(preview.items.map(\.id)).count==preview.items.count,
              preview.items.allSatisfy({ !existing.contains($0.id) }) else { return false }
        let time=timestamp()
        let items=preview.items.map { item in
            var next=item
            next.createdAt=time
            return next
        }
        list.items.append(contentsOf:items)
        list.pending=items.map(\.id)
        list.manualOrder=nil
        list.phase = .insert
        list.status = .ranking
        list.above=nil
        list.updatedAt=time
        var candidate=data
        candidate.lists[index]=list
        return await commit(candidate)
    }
}
