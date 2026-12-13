#include "addons/arc_touch.hpp"
#include <cassert>
#include <iostream>
using namespace wowee::addons;
int main(){
    using I=ArcClick::Intent;
    ArcClick gate;
    assert(!gate.take(I::Jump));
    gate.begin("ArcTouchDrag15","LeftButton");
    assert(!gate.take(I::Jump));
    gate.begin("ArcTouchKey15","RightButton");
    assert(!gate.take(I::Jump));
    gate.begin("ArcTouchKey15","LeftButton");
    assert(!gate.take(I::Use) && gate.take(I::Jump) && !gate.take(I::Jump));
    gate.begin("ArcTouchKey16","LeftButton");
    assert(gate.take(I::Use) && !gate.take(I::Use));
    gate.begin("ArcTouchKey16","LeftButton");
    gate.end();
    assert(!gate.take(I::Use));
    for (int n=0;n<=20;n++)
        assert(ArcTap::isKey("ArcTouchKey"+std::to_string(n))==(n>0 && n<=17));
    assert(!ArcTap::isKey("ArcTouchDrag1") && !ArcTap::isKey("ArcTouchKey01"));
    ArcTap tap;
    assert(!tap.canStart(1,false));
    assert(!tap.canStart(2,false));
    assert(tap.canStart(2,true));
    tap.claim(2,87);
    assert(!tap.canStart(3,true));
    assert(tap.finish(3,87)==0);
    tap.motion(2,87);
    assert(tap.finish(2,87)==87 && !tap.finish(2,87));
    tap.claim(2,87);
    tap.motion(2,30);
    assert(!tap.finish(2,87));
    tap.claim(2,87);
    assert(!tap.finish(2,0));
    tap.claim(2,87);
    assert(!tap.finish(2,26));
    tap.claim(2,87);
    assert(!tap.finish(1,0) && tap.finish(2,87)==87);
    assert(!tap.canStart(3,true));
    tap.claim(4,87);
    tap={};
    assert(!tap.finish(4,87));
    assert(unitUse(false,true,true)==ArcUse::None);
    assert(unitUse(false,false,false)==ArcUse::None);
    assert(unitUse(true,true,false)==ArcUse::Loot);
    assert(unitUse(false,false,true)==ArcUse::Talk);
    std::cout<<"PASS click gating, touch ownership, drag cancellation, reset, target selection\n";
}
