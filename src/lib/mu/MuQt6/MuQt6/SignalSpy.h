//
// Copyright (c) 2009, Jim Hourihan
// All rights reserved.
//
// SPDX-License-Identifier: Apache-2.0
//
#ifndef __MuQt__SignalSpy__h__
#define __MuQt__SignalSpy__h__
#include <iostream>
#include <vector>
#include <Mu/FunctionObject.h>
#include <Mu/Thread.h>
#include <QObject>
#include <QByteArray>
#include <QList>
#include <QMetaMethod>

namespace Mu
{

    // Qt 6.10 changed QSignalSpy to no longer inherit from QObject (it now
    // inherits from QList<QList<QVariant>> with a private d_ptr). The
    // original OpenRV SignalSpy : public QSignalSpy + Q_OBJECT pattern no
    // longer compiles. We replicate the bits of QSignalSpy we need (signal
    // argument-type tracking, qt_metacall hijack) on top of QObject directly.
    class SignalSpy : public QObject
    {
        Q_OBJECT

    public:
        enum Types
        {
            UnknownArg,
            IntArg,
            StringArg,
            BoolArg,
            PointArg,
            ObjectArg,
            ActionArg,
            ColorArg,
            TreeItemArg,
            ListItemArg,
            TableItemArg,
            StandardItemArg,
            ModelIndexArg,
            ItemSelectionArg,
            UrlArg,
            VariantArg
        };

        SignalSpy(QObject*, const char* signal, const Function* F, Process* p);

        virtual ~SignalSpy();

        int original_qt_metacall(QMetaObject::Call, int, void**);

        // The signal connected to.  Held as QMetaMethod so we can look up
        // QMetaType IDs for the signal's parameters at runtime.
        QMetaMethod signalMethod;

        // Per-arg QMetaType IDs, mirroring the old QSignalSpy::args list
        // that OpenRV's SignalSpy.cpp used to inspect via `this->args.at(i)`.
        QList<int> args;

        // Original signal string, kept for diagnostics.
        QByteArray sig;

    private:
        const Function* _F;
        Process* _process;
        const CallEnvironment* _env;
        std::vector<Types> _argTypes;
    };

} // namespace Mu

#endif // __MuQt__SignalSpy__h__
